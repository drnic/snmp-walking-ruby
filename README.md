# SnmpWalking

A Ruby gem and CLI tool for walking SNMP trees and monitoring network devices via SNMP protocol.

## Features

- Walk SNMP trees with automatic value type detection and formatting
- Support for both SNMPv2c and SNMPv3
- Monitor network interfaces and system information
- Intelligent formatting for:
  - MAC addresses
  - IP addresses
  - Time ticks (uptime)
  - Counter values
  - Binary and hex data

## Installation

Install the gem by executing:

```bash
gem install snmp-walking
```

Or add it to your Gemfile:

```bash
bundle add snmp-walking
```

## Usage

### Command Line Interface

```bash
Usage: snmp-walking [options]
    -h, --host HOST                  Router IP address (default: 192.168.20.1)
    -c, --community COMMUNITY        SNMP community string (default: public)
    -u, --username USERNAME          SNMPv3 username
    -p, --password PASSWORD          SNMPv3 password
    -v, --version                    Show version
    -w, --walk [OID]                 Walk SNMP tree (default: 1.3.6.1.2.1.1)
        --help                       Show this help message
```

### Examples

#### Walk SNMP tree

Walk the system information tree (1.3.6.1.2.1.1) on a device:

```bash
snmp-walking -h demo.pysnmp.com -w 1.3.6.1.2.1.1
```

#### Monitor a device with SNMPv2c

```bash
snmp-walking -h 192.168.1.1 -c private
```

#### Monitor a device with SNMPv3

```bash
snmp-walking -h 192.168.1.1 -u admin -p password
```

### Sample Output

#### Walking SNMP Tree

```
Walking SNMP tree starting at 1.3.6.1.2.1.1 on demo.pysnmp.com...
================================================================================

SNMPv2-MIB::sysDescr.0
  OID: 1.3.6.1.2.1.1.1.0
  Value: #SNMP Agent on .NET Standard [String]

SNMPv2-MIB::sysObjectID.0
  OID: 1.3.6.1.2.1.1.2.0
  Value: SNMPv2-SMI::internet [ObjectId]

SNMPv2-MIB::sysUpTime.0
  OID: 1.3.6.1.2.1.1.3.0
  Value: 8d 1h 53m 3s (69798391 ticks) [TimeTicks]

SNMPv2-MIB::sysContact.0
  OID: 1.3.6.1.2.1.1.4.0
  Value: UNKNOWN [String]

SNMPv2-MIB::sysName.0
  OID: 1.3.6.1.2.1.1.5.0
  Value: UNKNOWN [String]

SNMPv2-MIB::sysLocation.0
  OID: 1.3.6.1.2.1.1.6.0
  Value: 0x [Hex: 0 bytes]

SNMPv2-MIB::sysServices.0
  OID: 1.3.6.1.2.1.1.7.0
  Value: 72 [Integer]

SNMPv2-MIB::sysORLastChange.0
  OID: 1.3.6.1.2.1.1.8.0
  Value: 0d 0h 0m 0s (0 ticks) [TimeTicks]

================================================================================
Total OIDs found: 16
```

#### Monitoring Device (SNMPv2c)

When running without the `-w` flag, the tool will query system information and network interfaces:

```
Connecting to NetComm router at 192.168.20.1 using SNMPv2c...

=== System Information ===
System Description: NetComm NF10WV
SNMP Uptime: 10d 5h 23m 15s (89239500 ticks)
System Contact: admin@example.com
System Name: NetComm-Router
System Location: Home Office

=== Network Interfaces ===
Number of interfaces: 4

Interface 1: lo0
  Status: Up
  Speed: 0 bps

Interface 2: eth0
  Status: Up
  Speed: 1000 Mbps

Interface 3: eth1
  Status: Down
  Speed: 100 Mbps

Interface 4: wlan0
  Status: Up
  Speed: 300 Mbps
```

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake test` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at <https://github.com/drnic/snmp-walking>. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [code of conduct](https://github.com/drnic/snmp-walking/blob/develop/CODE_OF_CONDUCT.md).

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the SnmpWalking project's codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/drnic/snmp-walking/blob/develop/CODE_OF_CONDUCT.md).
