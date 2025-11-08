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

          if @options[:username] && @options[:password]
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
      end
    end
  end
end
