# frozen_string_literal: true

require "snmp"
require "optparse"

module Play
  module Netcomm
    module Router
      class CLI
        DEFAULT_HOST = "192.168.20.1"
        DEFAULT_COMMUNITY = "public"

        def initialize(args = ARGV)
          @args = args
          @options = {
            host: DEFAULT_HOST,
            community: DEFAULT_COMMUNITY,
            username: nil,
            password: nil,
            version: :SNMPv2c
          }
        end

        def run
          parse_options

          if @options[:walk]
            perform_walk
          elsif @options[:username] && @options[:password]
            monitor_snmpv3
          else
            monitor_snmpv2
          end
        rescue StandardError => e
          puts "Error: #{e.message}"
          exit 1
        end

        private

        def parse_options
          OptionParser.new do |opts|
            opts.banner = "Usage: play-netcomm-router [options]"

            opts.on("-h", "--host HOST", "Router IP address (default: #{DEFAULT_HOST})") do |host|
              @options[:host] = host
            end

            opts.on("-c", "--community COMMUNITY", "SNMP community string (default: #{DEFAULT_COMMUNITY})") do |community|
              @options[:community] = community
            end

            opts.on("-u", "--username USERNAME", "SNMPv3 username") do |username|
              @options[:username] = username
            end

            opts.on("-p", "--password PASSWORD", "SNMPv3 password") do |password|
              @options[:password] = password
            end

            opts.on("-v", "--version", "Show version") do
              puts "play-netcomm-router version #{Play::Netcomm::Router::VERSION}"
              exit
            end

            opts.on("-w", "--walk [OID]", "Walk SNMP tree (default: 1.3.6.1.2.1.1)") do |oid|
              @options[:walk] = oid || "1.3.6.1.2.1.1"
            end

            opts.on("--help", "Show this help message") do
              puts opts
              exit
            end
          end.parse!(@args)
        end

        def monitor_snmpv2
          puts "Connecting to NetComm router at #{@options[:host]} using SNMPv2c..."

          SNMP::Manager.open(
            host: @options[:host],
            community: @options[:community],
            version: :SNMPv2c
          ) do |manager|
            display_system_info(manager)
            display_interfaces(manager)
          end
        end

        def monitor_snmpv3
          puts "Connecting to NetComm router at #{@options[:host]} using SNMPv3..."

          SNMP::Manager.open(
            host: @options[:host],
            version: :SNMPv3,
            security_level: :auth_priv,
            auth_protocol: :md5,
            auth_password: @options[:password],
            priv_protocol: :des,
            priv_password: @options[:password],
            username: @options[:username]
          ) do |manager|
            display_system_info(manager)
            display_interfaces(manager)
          end
        end

        def display_system_info(manager)
          puts "\n=== System Information ==="

          info = {
            "System Description" => "1.3.6.1.2.1.1.1.0",
            "SNMP Uptime" => "1.3.6.1.2.1.1.3.0",
            "System Contact" => "1.3.6.1.2.1.1.4.0",
            "System Name" => "1.3.6.1.2.1.1.5.0",
            "System Location" => "1.3.6.1.2.1.1.6.0"
          }

          info.each do |label, oid|
            begin
              response = manager.get([oid])
              response.each_varbind do |vb|
                if label.include?("Uptime")
                  value = format_uptime(vb.value)
                else
                  value = vb.value.to_s
                end
                puts "#{label}: #{value}"
              end
            rescue SNMP::RequestTimeout
              puts "#{label}: [Timeout]"
            rescue StandardError => e
              puts "#{label}: [Error: #{e.message}]"
            end
          end
        end

        def display_interfaces(manager)
          puts "\n=== Network Interfaces ==="

          begin
            # Get interface count
            response = manager.get(["1.3.6.1.2.1.2.1.0"])
            ifNumber = response.varbind_list[0].value.to_i

            puts "Number of interfaces: #{ifNumber}"
            puts

            # Walk through interfaces
            manager.walk(["1.3.6.1.2.1.2.2.1.2"]) do |row|
              row.each do |vb|
                index = vb.name.to_s.split(".").last
                ifName = vb.value.to_s

                # Get additional info for this interface
                ifStatus = get_value(manager, "1.3.6.1.2.1.2.2.1.8.#{index}")
                ifSpeed = get_value(manager, "1.3.6.1.2.1.2.2.1.5.#{index}")

                puts "Interface #{index}: #{ifName}"
                puts "  Status: #{format_if_status(ifStatus)}"
                puts "  Speed: #{format_speed(ifSpeed)}" if ifSpeed
                puts
              end
            end
          rescue SNMP::RequestTimeout
            puts "Timeout while querying interfaces"
          rescue StandardError => e
            puts "Error querying interfaces: #{e.message}"
          end
        end

        def get_value(manager, oid)
          response = manager.get([oid])
          response.varbind_list[0].value.to_s
        rescue
          nil
        end

        def format_uptime(ticks_value)
          # TimeTicks is in hundredths of a second
          ticks = ticks_value.respond_to?(:to_i) ? ticks_value.to_i : ticks_value.to_s.to_i
          total_seconds = ticks / 100
          days = total_seconds / 86400
          hours = (total_seconds % 86400) / 3600
          minutes = (total_seconds % 3600) / 60
          seconds = total_seconds % 60

          "#{days}d #{hours}h #{minutes}m #{seconds}s (#{ticks} ticks)"
        end

        def format_if_status(status)
          case status.to_i
          when 1 then "Up"
          when 2 then "Down"
          when 3 then "Testing"
          else "Unknown (#{status})"
          end
        end

        def format_speed(speed)
          speed_mbps = speed.to_i / 1_000_000
          if speed_mbps > 0
            "#{speed_mbps} Mbps"
          else
            "#{speed.to_i} bps"
          end
        end

        def format_mac_address(octet_string)
          octet_string.unpack("C*").map { |b| "%02x" % b }.join(":")
        end

        def format_number(num)
          num.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse
        end

        def format_octet_string(octet_string, mib_name)
          # Check if it's printable ASCII first (most common)
          if octet_string.to_s.match?(/\A[\x20-\x7E]+\z/)
            return "#{octet_string} [String]"
          end

          # Check if it's a MAC address (6 bytes)
          if octet_string.length == 6
            return "#{format_mac_address(octet_string)} [MAC Address]"
          end

          # Check if it's an IPv4 address (4 bytes, non-printable)
          # This catches actual IP addresses stored as binary
          if octet_string.length == 4
            ip = octet_string.unpack("C*").join(".")
            return "#{ip} [IPv4 Address]"
          end

          # Otherwise show as hex dump for binary data
          if octet_string.length <= 16
            hex = octet_string.unpack("H*").first
            return "0x#{hex} [Hex: #{octet_string.length} bytes]"
          end

          # For longer binary data, just show length
          "Binary data (#{octet_string.length} bytes) [OctetString]"
        end

        def perform_walk
          puts "Walking SNMP tree starting at #{@options[:walk]} on #{@options[:host]}..."
          puts "=" * 80
          puts

          SNMP::Manager.open(
            host: @options[:host],
            community: @options[:community],
            version: :SNMPv2c
          ) do |manager|
            count = 0
            manager.walk(@options[:walk]) do |row|
              row.each do |vb|
                count += 1
                raw_oid = vb.name.to_str  # Numeric OID
                mib_name = vb.name.to_s   # MIB-translated name
                value = vb.value.to_s
                value_type = vb.value.class.name.split("::").last

                # Format value based on type
                if vb.value.is_a?(SNMP::TimeTicks)
                  value = "#{format_uptime(vb.value)} [TimeTicks]"
                elsif vb.value.is_a?(SNMP::IpAddress)
                  value = "#{vb.value} [IP Address]"
                elsif vb.value.is_a?(SNMP::OctetString)
                  value = format_octet_string(vb.value, mib_name)
                elsif vb.value.is_a?(SNMP::Counter32) || vb.value.is_a?(SNMP::Counter64)
                  formatted_num = format_number(vb.value.to_i)
                  value = "#{formatted_num} [#{value_type}]"
                elsif vb.value.is_a?(SNMP::Gauge32)
                  formatted_num = format_number(vb.value.to_i)
                  value = "#{formatted_num} [#{value_type}]"
                else
                  value = "#{value} [#{value_type}]"
                end

                puts "#{mib_name}"
                puts "  OID: #{raw_oid}"
                puts "  Value: #{value}"
                puts
              end
            end
            puts "=" * 80
            puts "Total OIDs found: #{count}"
          end
        end
      end
    end
  end
end
