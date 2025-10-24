# SNMP::Info
#
# Copyright (c) 2003-2012 Max Baker and SNMP::Info Developers
# All rights reserved.
#
# Portions Copyright (c) 2002-2003, Regents of the University of California
# All rights reserved.
#
# See COPYRIGHT at bottom

package SNMP::Info;

use warnings;
use strict;
use Exporter;
use SNMP;
use Carp;
use Scalar::Util ();
use Math::BigInt;
use NetAddr::IP::Lite ':lower';

@SNMP::Info::ISA       = qw/Exporter/;
@SNMP::Info::EXPORT_OK = qw//;

our (
    $VERSION, %FUNCS, %GLOBALS,   %MIBS,   %MUNGE,  $AUTOLOAD,
    $INIT,    $DEBUG, %SPEED_MAP, $NOSUCH, $BIGINT, $REPEATERS
);

$VERSION = '3.974000';

=head1 NAME

SNMP::Info - OO Interface to Network devices and MIBs through SNMP

=head1 VERSION

SNMP::Info - Version 3.974000

=head1 AUTHOR

SNMP::Info is maintained by team of Open Source authors headed by Eric Miller,
Bill Fenner, Max Baker, Jeroen van Ingen and Oliver Gorwits.

Please visit L<https://github.com/netdisco/snmp-info/> for the most up-to-date
list of developers.

SNMP::Info was originally created at UCSC for the Netdisco project L<http://netdisco.org>
by Max Baker.

=head1 DEVICES SUPPORTED

There are now generic classes for most types of device and so the authors
recommend loading SNMP::Info with AutoSpecify, and then reporting to the mail
list any missing functionality (such as neighbor discovery tables).

=head1 SYNOPSIS

 use SNMP::Info;

 my $info = SNMP::Info->new({
                            # Auto Discover your Device Class (Cisco, Juniper, etc ...)
                            AutoSpecify => 1,
                            Debug       => 1,

                            # 其余参数传递给SNMP::Session
                            DestHost    => 'router',
                            Community   => 'public',
                            Version     => 2

                            # SNMPv3参数参考
                            # Version   => 3
                            # SecLevel  => 'authPriv', # authPriv|authNoPriv|noAuthNoPriv
                            # SecName   => 'myuser',
                            # AuthProto => 'MD5',      # MD5|SHA
                            # AuthPass  => 'authp4ss',
                            # PrivProto => 'DES',      # DES|AES
                            # PrivPass  => 'pr1vp4ss',

                            # 较少使用的选项 - 查看 https://metacpan.org/pod/SNMP 获取完整列表
                            # Timeout => 15 * 1000000, # 微秒
                            # RemotePort => 161,
                            # NonIncreasing => 1
                           });

 my $err = $info->error();
 die $err if defined $err;
 # usually a wrong DestHost or Community or Version if you have trouble here

 my $name  = $info->name();
 my $class = $info->class();
 print "SNMP::Info is using this device class : $class\n";

 # 查找端口的双工状态
 my $interfaces = $info->interfaces();
 my $i_duplex   = $info->i_duplex();

 # 获取CDP邻居信息
 my $c_if       = $info->c_if();
 my $c_ip       = $info->c_ip();
 my $c_port     = $info->c_port();

 # 打印每个端口的数据
 foreach my $iid (keys %$interfaces){
    my $duplex = $i_duplex->{$iid};
    # 打印物理端口名称，而不是SNMP接口ID
    my $port  = $interfaces->{$iid};

    print "$port: ";
    print "$duplex duplex" if defined $duplex;

    # The CDP Table has table entries different than the interface tables.
    # So we use c_if to get the map from cdp table to interface table.

    my %c_map = reverse %$c_if;
    my $c_key = $c_map{$iid};
    unless (defined $c_key) {
         print "\n\n";
         next;
     }
    my $neighbor_ip   = $c_ip->{$c_key};
    my $neighbor_port = $c_port->{$c_key};

    print " connected to $neighbor_ip / $neighbor_port\n" if defined $neighbor_ip;
    print "\n";

 }

=head1 SUPPORT

Please direct all support, help, and bug requests to the snmp-info-users
Mailing List at L<http://lists.sourceforge.net/lists/listinfo/snmp-info-users>.

=head1 DESCRIPTION

SNMP::Info gives an object oriented interface to information obtained through
SNMP.

This module is geared towards network devices.  Subclasses exist for a number
of network devices and common MIBs.

The idea behind this module is to give a common interface to data from network
devices, leaving the device-specific hacks behind the scenes in subclasses.

In the SYNOPSIS example we fetch the name of all the ports on the device and
the duplex setting for that port with two methods -- interfaces() and
i_duplex().

The information may be coming from any number of MIB files and is very vendor
specific.  SNMP::Info provides you a common method for all supported devices.

Adding support for your own device is easy, and takes little SNMP knowledge.

The module is not limited to network devices. Any MIB or device can be given
an objected oriented front-end by making a module that consists of a couple
hashes.  See EXTENDING SNMP::INFO.

=head1 REQUIREMENTS

=over

=item 1. Net-SNMP

To use this module, you must have Net-SNMP installed on your system.
More specifically you need the Perl modules that come with it.

DO NOT INSTALL SNMP:: or Net::SNMP from CPAN!

The SNMP module is matched to an install of net-snmp, and must be installed
from the net-snmp source tree.

The Perl module C<SNMP> is found inside the net-snmp distribution.  Go to the
F<perl/> directory of the distribution to install it, or run
C<./configure --with-perl-modules> from the top directory of the net-snmp
distribution.

Net-SNMP can be found at http://net-snmp.sourceforge.net

Version 5.3.2 or greater is recommended.

Versions 5.0.1, 5.0301 and 5.0203 have issues with bulkwalk and are not supported.

B<Redhat Users>: Some versions that come with certain versions of
Redhat/Fedora don't have the Perl library installed.  Uninstall the RPM and
install by hand.

=item 2. MIBS

SNMP::Info operates on textual descriptors found in MIBs.

If you are using SNMP::Info separate from Netdisco,
download the Netdisco MIB package at L<https://github.com/netdisco/netdisco-mibs/releases/latest/>

Make sure that your snmp.conf is updated to point to your MIB directory
and that the MIBs are world-readable.

=back

=head1 DESIGN GOALS

=over

=item 1. Use of textual MIB leaf identifier and enumerated values

=over

=item * All values are retrieved via MIB Leaf node names

For example SNMP::Info has an entry in its %GLOBALS hash for ``sysName''
instead of 1.3.6.1.2.1.1.5.

=item * Data returned is in the enumerated value form.

For Example instead of looking up 1.3.6.1.2.1.2.2.1.3 and getting back C<23>

SNMP::Info will ask for C<RFC1213-MIB::ifType> and will get back C<ppp>.

=back

=item 2. SNMP::Info is easily extended to new devices

You can create a new subclass for a device by providing four hashes :
%GLOBALS, %MIBS, %FUNCS, and %MUNGE.

Or you can override any existing methods from a parent class by making a short
subroutine.

See the section EXTENDING SNMP::INFO for more details.

When you make a new subclass for a device, please be sure to send it back
to the developers (via a github pull request or the mailing list) for inclusion
in the next version.

=back

=head1 SUBCLASSES

These are the subclasses that implement MIBs and support devices:

Required MIBs not included in the install instructions above are noted here.

=head2 MIB Subclasses

These subclasses implement method to access one or more MIBs.  These are not
used directly, but rather inherited from device subclasses.

For more info run C<perldoc> on any of the following module names.

=over

=item SNMP::Info::AdslLine

SNMP Interface to the ADSL-LINE-MIB for ADSL interfaces.

Requires the F<ADSL-LINE-MIB>, down loadable from Cisco.

See documentation in L<SNMP::Info::AdslLine> for details.

=item SNMP::Info::Aggregate

SNMP Interface to F<IF-MIB> C<ifStackTable> Aggregated Links

See documentation in L<SNMP::Info::Aggregate> for details.

=item SNMP::Info::Airespace

F<AIRESPACE-WIRELESS-MIB> and F<AIRESPACE-SWITCHING-MIB>.  Inherited by
devices based on the Airespace wireless platform.

See documentation in L<SNMP::Info::Airespace> for details.

=item SNMP::Info::AMAP

F<ALCATEL-IND1-INTERSWITCH-PROTOCOL-MIB>.  Alcatel Mapping Adjacency
Protocol (AMAP) Support.

See documentation in L<SNMP::Info::AMAP> for details.

=item SNMP::Info::Bridge

F<BRIDGE-MIB> (RFC1286).  F<Q-BRIDGE-MIB>. Inherited by devices with Layer2
support.

See documentation in L<SNMP::Info::Bridge> for details.

=item SNMP::Info::CDP

F<CISCO-CDP-MIB>.  Cisco Discovery Protocol (CDP) Support.  Inherited by
Cisco, Enterasys, and HP devices.

See documentation in L<SNMP::Info::CDP> for details.

=item SNMP::Info::CiscoAgg

SNMP Interface to Cisco Aggregated Links

See documentation in L<SNMP::Info::CiscoAgg> for details.

=item SNMP::Info::CiscoBGP

F<CISCO-BGP4-MIB>.  Cisco BGPv4 support.  Inherited by Cisco devices with
Layer3 support.

See documentation in L<SNMP::Info::CiscoBGP> for details.

=item SNMP::Info::CiscoConfig

F<CISCO-CONFIG-COPY-MIB>, F<CISCO-FLASH-MIB>, and F<OLD-CISCO-SYS-MIB>.
These OIDs facilitate the writing of configuration files.

See documentation in L<SNMP::Info::CiscoConfig> for details.

=item SNMP::Info::CiscoPortSecurity

F<CISCO-PORT-SECURITY-MIB> and F<CISCO-PAE-MIB>.

See documentation in L<SNMP::Info::CiscoPortSecurity> for details.

=item SNMP::Info::CiscoPower

F<CISCO-POWER-ETHERNET-EXT-MIB>.

See documentation in L<SNMP::Info::CiscoPower> for details.

=item SNMP::Info::CiscoQOS

F<CISCO-CLASS-BASED-QOS-MIB>. A collection of OIDs providing information about
a Cisco device's QOS config.

See documentation in L<SNMP::Info::CiscoQOS> for details.

=item SNMP::Info::CiscoRTT

F<CISCO-RTTMON-MIB>. A collection of OIDs providing information about a Cisco
device's RTT values.

See documentation in L<SNMP::Info::CiscoRTT> for details.

=item SNMP::Info::CiscoStack

F<CISCO-STACK-MIB>.

See documentation in L<SNMP::Info::CiscoStack> for details.

=item SNMP::Info::CiscoStats

F<OLD-CISCO-CPU-MIB>, F<CISCO-PROCESS-MIB>, and F<CISCO-MEMORY-POOL-MIB>.
Provides common interfaces for memory, cpu, and os statistics for Cisco
devices.

See documentation in L<SNMP::Info::CiscoStats> for details.

=item SNMP::Info::CiscoStpExtensions

F<CISCO-STP-EXTENSIONS-MIB>

See documentation in L<SNMP::Info::CiscoStpExtensions> for details.

=item SNMP::Info::CiscoVTP

F<CISCO-VTP-MIB>, F<CISCO-VLAN-MEMBERSHIP-MIB>,
F<CISCO-VLAN-IFTABLE-RELATIONSHIP-MIB>

See documentation in L<SNMP::Info::CiscoVTP> for details.

=item SNMP::Info::DocsisCM

SNMP Interface for DOCSIS Cable Modems

See documentation in L<SNMP::Info::DocsisCM> for details.

=item SNMP::Info::DocsisHE

SNMP Interface for DOCSIS CMTS

See documentation in L<SNMP::Info::DocsisHE> for details.

=item SNMP::Info::EDP

Extreme Discovery Protocol.  F<EXTREME-EDP-MIB>

See documentation in L<SNMP::Info::EDP> for details.

=item SNMP::Info::Entity

F<ENTITY-MIB>.  Used for device info in Cisco and other vendors.

See documentation in L<SNMP::Info::Entity> for details.

=item SNMP::Info::EtherLike

F<EtherLike-MIB> (RFC1398) - Some Layer3 devices implement this MIB, as well
as some Aironet Layer 2 devices (non Cisco).

See documentation in L<SNMP::Info::EtherLike> for details.

=item SNMP::Info::FDP

Foundry (Brocade) Discovery Protocol.  F<FOUNDRY-SN-SWITCH-GROUP-MIB>

See documentation in L<SNMP::Info::FDP> for details.

=item SNMP::Info::IEEE802_Bridge

SNMP Interface to data available through the F<IEEE8021-Q-BRIDGE-MIB>

See documentation in L<SNMP::Info::IEEE802_Bridge> for details.

=item SNMP::Info::IEEE802dot11

F<IEEE802dot11-MIB>.  A collection of OIDs providing information about
standards based 802.11 wireless devices.

See documentation in L<SNMP::Info::IEEE802dot11> for details.

=item SNMP::Info::IEEE802dot3ad

SNMP Interface to IEEE Aggregated Links.  F<IEEE8023-LAG-MIB>

See documentation in L<SNMP::Info::IEEE802dot3ad> for details.

=item SNMP::Info::IPv6

SNMP Interface for obtaining configured IPv6 addresses and mapping IPv6
addresses to MAC addresses and interfaces, using information from F<IP-MIB>,
F<IPV6-MIB> and/or F<CISCO-IETF-IP-MIB>.

See documentation in L<SNMP::Info::IPv6> for details.

=item SNMP::Info::LLDP

F<LLDP-MIB>, F<LLDP-EXT-DOT1-MIB>, and F<LLDP-EXT-DOT3-MIB>.  Link Layer
Discovery Protocol (LLDP) Support.

See documentation in L<SNMP::Info::LLDP> for details.

=item SNMP::Info::MAU

F<MAU-MIB> (RFC2668).  Some Layer2 devices use this for extended Ethernet
(Medium Attachment Unit) interface information.

See documentation in L<SNMP::Info::MAU> for details.

=item SNMP::Info::MRO

Method resolution introspection for SNMP::Info

See documentation in L<SNMP::Info::MRO> for details.

=item SNMP::Info::NortelStack

F<S5-AGENT-MIB>, F<S5-CHASSIS-MIB>.

See documentation in L<SNMP::Info::NortelStack> for details.

=item SNMP::Info::PortAccessEntity

F<IEEE8021-PAE-MIB>

See documentation in L<SNMP::Info::PortAccessEntity> for details.

=item SNMP::Info::PowerEthernet

F<POWER-ETHERNET-MIB>

See documentation in L<SNMP::Info::PowerEthernet> for details.

=item SNMP::Info::RapidCity

F<RAPID-CITY>.  Inherited by Avaya switches for duplex and VLAN information.

See documentation in L<SNMP::Info::RapidCity> for details.

=item SNMP::Info::SONMP

SynOptics Network Management Protocol (SONMP) F<SYNOPTICS-ROOT-MIB>,
F<S5-ETH-MULTISEG-TOPOLOGY-MIB>.  Inherited by
Avaya/Nortel/Bay/Synoptics switches and hubs.

See documentation in L<SNMP::Info::SONMP> for details.

=back

=head2 Device Subclasses

These subclasses inherit from one or more classes to provide a common
interface to data obtainable from network devices.

All the required MIB files are included in the netdisco-mib package.
(See Above).

=over 4

=item SNMP::Info::Layer1

Generic Layer1 Device subclass.

See documentation in L<SNMP::Info::Layer1> for details.

=over 4

=item SNMP::Info::Layer1::Allied

Subclass for Allied Telesis Repeaters / Hubs.

Requires F<ATI-MIB>

See documentation in L<SNMP::Info::Layer1::Allied> for details.

=item SNMP::Info::Layer1::Asante

Subclass for Asante 1012 Hubs.

Requires F<ASANTE-HUB1012-MIB>

See documentation in L<SNMP::Info::Layer1::Asante> for details.

=item SNMP::Info::Layer1::Bayhub

Subclass for Nortel/Bay hubs.  This includes System 5000, 100 series,
200 series, and probably more.

See documentation in L<SNMP::Info::Layer1::Bayhub> for details.

=item SNMP::Info::Layer1::Cyclades

Subclass for Cyclades/Avocent terminal servers.

See documentation in L<SNMP::Info::Layer1::Cyclades> for details.

=item SNMP::Info::Layer1::S3000

Subclass for Bay/Synoptics hubs.  This includes System 3000, 281X, and
probably more.

See documentation in L<SNMP::Info::Layer1::S3000> for details.

=back

=item SNMP::Info::Layer2

Generic Layer2 Device subclass.

See documentation in L<SNMP::Info::Layer2> for details.

=over

=item SNMP::Info::Layer2::3Com

Subclass for L2 3Com Switches.

See documentation in L<SNMP::Info::Layer2::3Com> for details.

=item SNMP::Info::Layer2::Adtran

Subclass for Adtran devices.

See documentation in L<SNMP::Info::Layer2::Adtran> for details.

=item SNMP::Info::Layer2::Aerohive

Subclass for Aerohive / Extreme access points.

See documentation in L<SNMP::Info::Layer2::Aerohive> for details.

=item SNMP::Info::Layer2::Airespace

Subclass for Cisco (Airespace) wireless controllers.

See documentation in L<SNMP::Info::Layer2::Airespace> for details.

=item SNMP::Info::Layer2::Aironet

Class for Cisco Aironet wireless devices that run IOS.  See also
L<SNMP::Info::Layer3::Aironet> for Aironet devices that don't run IOS.

See documentation in L<SNMP::Info::Layer2::Aironet> for details.

=item SNMP::Info::Layer2::Allied

Allied Telesis switches.

See documentation in L<SNMP::Info::Layer2::Allied> for details.

=item SNMP::Info::Layer2::Atmedia

Subclass for atmedia encryptors.

See documentation in L<SNMP::Info::Layer2::Atmedia> for details.

=item SNMP::Info::Layer2::Baystack

Subclass for Avaya/Nortel/Bay Ethernet Switch/Baystack switches.  This
includes 303, 304, 350, 380, 410, 420, 425, 450, 460, 470 series,
2500 series, 4000 series, 5000 series, Business Ethernet Switch (BES),
Business Policy Switch (BPS), VSP 7000 series, and probably others.

See documentation in L<SNMP::Info::Layer2::Baystack> for details.

=item SNMP::Info::Layer2::C1900

Subclass for Cisco Catalyst 1900 and 1900c Devices running CatOS.

See documentation in L<SNMP::Info::Layer2::C1900> for details.

=item SNMP::Info::Layer2::C2900

Subclass for Cisco Catalyst 2900, 2950, 3500XL, and 3548 devices running IOS.

See documentation in L<SNMP::Info::Layer2::C2900> for details.

=item SNMP::Info::Layer2::Catalyst

Subclass for Cisco Catalyst switches running CatOS.  These switches usually
report a model number that starts with C<wsc>.   Note that this class
does not support everything that has the name Catalyst.

See documentation in L<SNMP::Info::Layer2::Catalyst> for details.

=item SNMP::Info::Layer2::Centillion

Subclass for Nortel/Bay Centillion and 5000BH ATM switches.

See documentation in L<SNMP::Info::Layer2::Centillion> for details.

=item SNMP::Info::Layer2::Cisco

Generic Cisco subclass for layer 2 devices that are not yet supported
in more specific subclasses and the base layer 2 Cisco class for
other device specific layer 2 Cisco classes.

See documentation in L<SNMP::Info::Layer2::Cisco> for details.

=item SNMP::Info::Layer2::CiscoSB

Subclass for Cisco's "Small Business" product line, acquired from
Linksys.  This currently comprises the Sx300/500 line of switches.

See documentation in L<SNMP::Info::Layer2::CiscoSB> for details.

=item SNMP::Info::Layer2::Exinda

Subclass for Exinda / GFI Network Orchestrator traffic shapers.

See documentation in L<SNMP::Info::Layer2::Exinda> for details.

=item SNMP::Info::Layer2::Hirschmann

Subclass for Hirschmann switches

See documentation in L<SNMP::Info::Layer2::Hirschmann> for details.

=item SNMP::Info::Layer2::HP

Subclass for more recent HP Procurve Switches.

Requires F<HP-ICF-OID> and F<ENTITY-MIB> downloaded from HP.

See documentation in L<SNMP::Info::Layer2::HP> for details.

=item SNMP::Info::Layer2::HP4000

Subclass for older HP Procurve Switches

Requires F<HP-ICF-OID> and F<ENTITY-MIB> downloaded from HP.

See documentation in L<SNMP::Info::Layer2::HP4000> for details.

=item SNMP::Info::Layer2::HPVC

Subclass for HP Virtual Connect Switches

See documentation in L<SNMP::Info::Layer2::HPVC> for details.

=item SNMP::Info::Layer2::Kentrox

Class for Kentrox DataSMART DSU/CSU.

See documentation in L<SNMP::Info::Layer2::Kentrox> for details.

=item SNMP::Info::Layer2::N2270

Subclass for Nortel 2270 wireless switches.

See documentation in L<SNMP::Info::Layer2::N2270> for details.

=item SNMP::Info::Layer2::NAP222x

Subclass for Nortel 222x series wireless access points.

See documentation in L<SNMP::Info::Layer2::NAP222x> for details.

=item SNMP::Info::Layer2::Netgear

Subclass for Netgear switches

See documentation in L<SNMP::Info::Layer2::Netgear> for details.

=item SNMP::Info::Layer2::Nexans

Subclass for Nexans switches

See documentation in L<SNMP::Info::Layer2::Nexans> for details.

=item SNMP::Info::Layer2::NWSS2300

SNMP Interface to Avaya (Trapeze) Wireless Controllers

See documentation in L<SNMP::Info::Layer2::NWSS2300> for details.

=item SNMP::Info::Layer2::Orinoco

Subclass for Orinoco/Proxim wireless access points.

See documentation in L<SNMP::Info::Layer2::Orinoco> for details.

=item SNMP::Info::Layer2::Trapeze

SNMP Interface to Juniper (Trapeze) Wireless Controllers

See documentation in L<SNMP::Info::Layer2::Trapeze> for details.

=item SNMP::Info::Layer2::Sixnet

SNMP Interface to Sixnet industrial switches

See documentation in L<SNMP::Info::Layer2::Sixnet> for details.

=item SNMP::Info::Layer2::Ubiquiti

SNMP Interface to Ubiquiti Access Points and other devices

See documentation in L<SNMP::Info::Layer2::Ubiquiti> for details.

=item SNMP::Info::Layer2::ZyXEL_DSLAM

Zyxel DSLAMs.  Need I say more?

See documentation in L<SNMP::Info::Layer2::ZyXEL_DSLAM> for details.

=back

=item SNMP::Info::Layer3

Generic Layer3 and Layer2+3 Device subclass.

See documentation in L<SNMP::Info::Layer3> for details.

=over

=item SNMP::Info::Layer3::Aironet

Subclass for Cisco Aironet wireless access points (AP) not running IOS. These
are usually older devices.

Note L<SNMP::Info::Layer2::Aironet>

See documentation in L<SNMP::Info::Layer3::Aironet> for details.

=item SNMP::Info::Layer3::AlcatelLucent

Alcatel-Lucent OmniSwitch Class.

See documentation in L<SNMP::Info::Layer3::AlcatelLucent> for details.

=item SNMP::Info::Layer3::AlteonAD

Subclass for Radware Alteon Series ADC switches and Nortel BladeCenter
Layer2-3 GbE Switch Modules.

See documentation in L<SNMP::Info::Layer3::AlteonAD> for details.

=item SNMP::Info::Layer3::Altiga

See documentation in L<SNMP::Info::Layer3::Altiga> for details.

=item SNMP::Info::Layer3::Meraki

See documentation in L<SNMP::Info::Layer3::Meraki> for details.

=item SNMP::Info::Layer3::Arista

See documentation in L<SNMP::Info::Layer3::Arista> for details.

=item SNMP::Info::Layer3::Aruba

Subclass for Aruba wireless switches.

See documentation in L<SNMP::Info::Layer3::Aruba> for details.

=item SNMP::Info::Layer3::ArubaCX

SNMP Interface to L3 Devices running ArubaOS-CX

See documentation in L<SNMP::Info::Layer3::ArubaCX> for details.

=item SNMP::Info::Layer3::BayRS

Subclass for Avaya/Nortel/Bay Multiprotocol/BayRS routers.  This includes
BCN, BLN, ASN, ARN, AN, 2430, and 5430 routers.

See documentation in L<SNMP::Info::Layer3::BayRS> for details.

=item SNMP::Info::Layer3::BlueCoatSG

Subclass for BlueCoat SG series proxy devices.

See documentation in L<SNMP::Info::Layer3::BlueCoatSG> for details.

=item SNMP::Info::Layer3::C1300

See documentation in L<SNMP::Info::Layer3::C1300> for details.

=item SNMP::Info::Layer3::C3550

Subclass for Cisco Catalyst 3550,3540,3560 2/3 switches running IOS.

See documentation in L<SNMP::Info::Layer3::C3550> for details.

=item SNMP::Info::Layer3::C4000

This class covers Catalyst 4000s and 4500s.

See documentation in L<SNMP::Info::Layer3::C4000> for details.

=item SNMP::Info::Layer3::C6500

This class covers Catalyst 6500 series running CatOS or IOS, as well as
Catalyst 2960, 2970, 3750 and 3850 series, including blade switches
CBS30x0 and CBS31x0 series, all running IOS.

See documentation in L<SNMP::Info::Layer3::C6500> for details.

=item SNMP::Info::Layer3::CheckPoint

Subclass for CheckPoint devices.

See documentation in L<SNMP::Info::Layer3::CheckPoint> for details.

=item SNMP::Info::Layer3::Ciena

Subclass for Ciena devices.

See documentation in L<SNMP::Info::Layer3::Ciena> for details.

=item SNMP::Info::Layer3::Cisco

This is a simple wrapper around layer 3 for IOS devices and the base layer 3
Cisco class for other device specific layer 3 Cisco classes.

See documentation in L<SNMP::Info::Layer3::Cisco> for details.

=item SNMP::Info::Layer3::CiscoASA

Subclass for Cisco Adaptive Security Appliances.

See documentation in L<SNMP::Info::Layer3::CiscoASA> for details.

=item SNMP::Info::Layer3::CiscoFWSM

Subclass for Cisco Firewall Services Modules.

See documentation in L<SNMP::Info::Layer3::CiscoFWSM> for details.

=item SNMP::Info::Layer3::CiscoSwitch

Base class for L3 Cisco switches.  See documentation in
L<SNMP::Info::Layer3::CiscoSwitch> for details.

=item SNMP::Info::Layer3::Contivity

Subclass for Avaya/Nortel Contivity/VPN Routers.

See documentation in L<SNMP::Info::Layer3::Contivity> for details.

=item SNMP::Info::Layer3::Cumulus

Subclass for Cumulus Networks Routers.

See documentation in L<SNMP::Info::Layer3::Cumulus> for details.

=item SNMP::Info::Layer3::Dell

Subclass for Dell PowerConnect switches. The IBM BladeCenter
Gigabit Ethernet Switch Module and some Linksys switches
also use this module based upon MIB support.

See documentation in L<SNMP::Info::Layer3::Dell> for details.

=item SNMP::Info::Layer3::DLink

Subclass for DLink devices.

See documentation in L<SNMP::Info::Layer3::DLink> for details.

=item SNMP::Info::Layer3::EdgeSwitch

Subclass for Broadcom EdgeSwitch devices.

See documentation in L<SNMP::Info::Layer3::EdgeSwitch> for details.

=item SNMP::Info::Layer3::Enterasys

Subclass for Enterasys devices.

See documentation in L<SNMP::Info::Layer3::Enterasys> for details.

=item SNMP::Info::Layer3::ERX

Subclass for Juniper ERX switches.

See documentation in L<SNMP::Info::Layer3::ERX> for details.

=item SNMP::Info::Layer3::Extreme

Subclass for Extreme Networks switches.

See documentation in L<SNMP::Info::Layer3::Extreme> for details.

=item SNMP::Info::Layer3::ExtremeWing

Subclass for Extreme WiNG APs.

See documentation in L<SNMP::Info::Layer3::ExtremeWing> for details.

=item SNMP::Info::Layer3::F5

Subclass for F5 devices.

See documentation in L<SNMP::Info::Layer3::F5> for details.

=item SNMP::Info::Layer3::Force10

Subclass for Force10 devices.

See documentation in L<SNMP::Info::Layer3::Force10> for details.

=item SNMP::Info::Layer3::Fortinet

Subclass for Fortinet devices.

See documentation in L<SNMP::Info::Layer3::Fortinet> for details.

=item SNMP::Info::Layer3::Foundry

Subclass for Brocade (Foundry) Network devices.

See documentation in L<SNMP::Info::Layer3::Foundry> for details.

=item SNMP::Info::Layer3::Genua

Subclass for Genua security devices.

See documentation in L<SNMP::Info::Layer3::Genua> for details.

=item SNMP::Info::Layer3::H3C

SNMP Interface to Layer 3 Devices, H3C & HP A-series.

See documentation in L<SNMP::Info::Layer3::H3C> for details.

=item SNMP::Info::Layer3::HP9300

Subclass for HP network devices which Foundry Networks was the
Original Equipment Manufacturer (OEM) such as the HP ProCurve 9300 and 6300 series.

See documentation in L<SNMP::Info::Layer3::HP9300> for details.

=item SNMP::Info::Layer3::Huawei

SNMP Interface to Huawei Layer 3 switches and routers.

See documentation in L<SNMP::Info::Layer3::Huawei> for details.

=item SNMP::Info::Layer3::IBMGbTor

SNMP Interface to IBM Rackswitch (formerly Blade Network Technologies)
network devices. Lenovo acquired these from IBM and is now selling
them under the Lenovo brand.

See documentation in L<SNMP::Info::Layer3::IBMGbTor> for details.

=item SNMP::Info::Layer3::Juniper

Subclass for Juniper devices.

See documentation in L<SNMP::Info::Layer3::Juniper> for details.

=item SNMP::Info::Layer3::Lantronix

Subclass for Lantronix devices.

See documentation in L<SNMP::Info::Layer3::Lantronix> for details.

=item SNMP::Info::Layer3::Lenovo

Subclass for Lenovo switches running CNOS.

See documentation in L<SNMP::Info::Layer3::Lenovo> for details.

=item SNMP::Info::Layer3::Microsoft

Subclass for Generic Microsoft Routers running Microsoft Windows OS.

See documentation in L<SNMP::Info::Layer3::Microsoft> for details.

=item SNMP::Info::Layer3::Mikrotik

Subclass for Mikrotik devices running RouterOS.

See documentation in L<SNMP::Info::Layer3::Mikrotik> for details.

=item SNMP::Info::Layer3::N1600

Subclass for Avaya/Nortel Ethernet Routing Switch 1600 series.

See documentation in L<SNMP::Info::Layer3::N1600> for details.

=item SNMP::Info::Layer3::Netonix

Subclass for Netonix switches.

See documentation in L<SNMP::Info::Layer3::Netonix> for details.

=item SNMP::Info::Layer3::NetSNMP

Subclass for host systems running Net-SNMP.

See documentation in L<SNMP::Info::Layer3::NetSNMP> for details.

=item SNMP::Info::Layer3::Netscreen

Subclass for Juniper NetScreen.

See documentation in L<SNMP::Info::Layer3::Netscreen> for details.

=item SNMP::Info::Layer3::Nexus

Subclass for Cisco Nexus devices running NX-OS.

See documentation in L<SNMP::Info::Layer3::Nexus> for details.

=item SNMP::Info::Layer3::OneAccess

Subclass for OneAccess routers.

See documentation in L<SNMP::Info::Layer3::OneAccess> for details.

=item SNMP::Info::Layer3::PacketFront

Subclass for PacketFront DRG series CPE.

See documentation in L<SNMP::Info::Layer3::PacketFront> for details.

=item SNMP::Info::Layer3::PaloAlto

Subclass for Palo Alto firewalls.

See documentation in L<SNMP::Info::Layer3::PaloAlto> for details.

=item SNMP::Info::Layer3::Passport

Subclass for Avaya/Nortel Ethernet Routing Switch/Passport 8000 series,
Accelar, and VSP 9000 series switches.

See documentation in L<SNMP::Info::Layer3::Passport> for details.

=item SNMP::Info::Layer3::Pf

Subclass for FreeBSD-Based Firewalls using Pf /Pf Sense

See documentation in L<SNMP::Info::Layer3::Pf> for details.

=item SNMP::Info::Layer3::Pica8

Subclass for Pica8 devices.

See documentation in L<SNMP::Info::Layer3::Pica8> for details.

=item SNMP::Info::Layer3::Redlion

Subclass for redlion routers.

See documentation in L<SNMP::Info::Layer3::Redlion> for details.

=item SNMP::Info::Layer3::SilverPeak

Subclass for SilverPeak devices.

See documentation in L<SNMP::Info::Layer3::SilverPeak> for details.

=item SNMP::Info::Layer3::Scalance

Subclass for Siemens Scalance devices.

See documentation in L<SNMP::Info::Layer3::Scalance> for details.

=item SNMP::Info::Layer3::SonicWALL

Subclass for generic SonicWALL devices.

See documentation in L<SNMP::Info::Layer3::SonicWALL> for details.

=item SNMP::Info::Layer3::Steelfusion

Subclass for Riverbed Steelfusion WAN optimization appliances.

See documentation in L<SNMP::Info::Layer3::Steelfusion> for details.

=item SNMP::Info::Layer3::Steelhead

Subclass for Riverbed Steelhead WAN optimization appliances.

See documentation in L<SNMP::Info::Layer3::Steelhead> for details.

=item SNMP::Info::Layer3::SteelheadEx

Subclass for Riverbed SteelheadEx WAN optimization appliances.

See documentation in L<SNMP::Info::Layer3::SteelheadEx> for details.

=item SNMP::Info::Layer3::Sun

Subclass for Generic Sun Routers running SunOS.

See documentation in L<SNMP::Info::Layer3::Sun> for details.

=item SNMP::Info::Layer3::Tasman

Subclass for Avaya Secure Routers.

See documentation in L<SNMP::Info::Layer3::Tasman> for details.

=item SNMP::Info::Layer3::Teltonika

Subclass for Teltonika RUT9xx series routers.

See documentation in L<SNMP::Info::Layer3::Teltonika> for details.

=item SNMP::Info::Layer3::Timetra

Alcatel-Lucent SR Class.

See documentation in L<SNMP::Info::Layer3::Timetra> for details.

=item SNMP::Info::Layer3::VyOS

Subclass for VyOS routers.

See documentation in L<SNMP::Info::Layer3::VyOS> for details.

=item SNMP::Info::Layer3::VMware

Subclass for VMware ESXi hosts.

See documentation in L<SNMP::Info::Layer3::VMware> for details.

=item SNMP::Info::Layer3::Whiterabbit

Subclass for whiterabbit devices.

See documentation in L<SNMP::Info::Layer3::Whiterabbit> for details.

=back

=back

=over 4

=item SNMP::Info::Layer7

Generic Layer7 Devices.

See documentation in L<SNMP::Info::Layer7> for details.

=over 4

=item SNMP::Info::Layer7::APC

Subclass for APC UPS devices.

See documentation in L<SNMP::Info::Layer7::APC> for details.

=item SNMP::Info::Layer7::Arbor

Subclass for Arbor appliances.

See documentation in L<SNMP::Info::Layer7::Arbor> for details.

=item SNMP::Info::Layer7::CiscoIPS

Subclass for Cisco IPS devices.

See documentation in L<SNMP::Info::Layer7::CiscoIPS> for details.

=item SNMP::Info::Layer7::Gigamon

Subclass for Gigamon devices.

See documentation in L<SNMP::Info::Layer7::Gigamon> for details.

=item SNMP::Info::Layer7::HWGroup

Subclass for HW Group devices.

See documentation in L<SNMP::Info::Layer7::HWGroup> for details.

=item SNMP::Info::Layer7::Liebert

Subclass for Liebert devices.

See documentation in L<SNMP::Info::Layer7::Liebert> for details.

=item SNMP::Info::Layer7::Neoteris

Subclass for Pulse Secure / Juniper SSL VPN appliances.

See documentation in L<SNMP::Info::Layer7::Neoteris> for details.

=item SNMP::Info::Layer7::Netscaler

Subclass for Citrix Netscaler appliances.

See documentation in L<SNMP::Info::Layer7::Netscaler> for details.

=item SNMP::Info::Layer7::Stormshield

Subclass for Stormshield Network Security appliances.

See documentation in L<SNMP::Info::Layer7::Stormshield> for details.


=back

=back

=head1 Thanks

Thanks for testing and coding help (in no particular order) to :
Alexander Barthel, Andy Ford, Alexander Hartmaier, Andrew Herrick, Alex
Kramarov, Bernhard Augenstein, Bradley Baetz, Brian Chow, Brian Wilson,
Carlos Vicente, Dana Watanabe, David Pinkoski, David Sieborger, Douglas
McKeown, Greg King, Ivan Auger, Jean-Philippe Luiggi, Jeroen van Ingen,
Justin Hunter, Kent Hamilton, Matthew Tuttle, Michael Robbert, Mike Hunter,
Nicolai Petri, Ralf Gross, Robert Kerr, Nick Nauwelaerts and people listed
on the Netdisco README!

=head1 USAGE

=head2 Constructor

=over

=item new()

Creates a new object and connects via SNMP::Session.

Always returns an SNMP::Info instance, and you should always check for
error() as in SYNOPSIS above to be sure of success.

Will take a bare list of key/value options but we recommend a HASH ref
as in the example below and SYNOPSIS, to catch syntax errors.

 my $info = SNMP::Info->({ 'Debug'             => 1,
                           'AutoSpecify'       => 1,
                           'BigInt'            => 1,
                           'BulkWalk'          => 1,
                           'BulkRepeaters'     => 20,
                           'LoopDetect'        => 1,
                           'IgnoreNetSNMPConf' => 1,
                           'DestHost'          => 'myrouter',
                           'Community'         => 'public',
                           'Version'           => 2,
                           'MibDirs'           => ['dir1','dir2','dir3'],
                        });

SNMP::Info Specific Arguments :

=over

=item AutoSpecify

Returns an object of a more specific device class

(default 0, which means "off")

=item BigInt

Return Math::BigInt objects for 64 bit counters.  Sets on a global scope,
not object.

(default 0, which means "off")

=item BulkWalk

Set to C<0> to turn off BULKWALK commands for SNMPv2 connections.

Note that BULKWALK is turned off for Net-SNMP versions 5.1.x because of a bug.

(default 1, which means "on")

=item BulkRepeaters

Set number of MaxRepeaters for BULKWALK operation.  See
C<perldoc SNMP> -> bulkwalk() for more info.

(default 20)

=item LoopDetect

Detects looping during getnext table column walks by comparing IIDs for each
instance.  A loop is detected if the same IID is seen more than once and the
walk is aborted.  Note:  This will not detect loops during a bulkwalk
operation, Net-SNMP's internal bulkwalk function must detect the loop.

Set to C<0> to turn off loop detection.

(default 1, which means "on")

=item IgnoreNetSNMPConf

Net-SNMP version 5.0 and higher read configuration files, snmp.conf or
snmp.local.conf, from /etc/snmp, /usr/share/snmp, /usr/lib(64)/snmp, or
$HOME/.snmp and uses those settings to automatically parse MIB files, etc.

Set to C<1> "on" to ignore Net-SNMP configuration files by overriding the
C<SNMPCONFPATH> environmental variable during object initialization. Note:
MibDirs must be defined or Net-SNMP will not be able to load MIBs and
initialize the object.

(default 0, which means "off")

=item Debug

Prints Lots of debugging messages.
Pass 2 to print even more debugging messages.

(default 0, which means "off")

=item DebugSNMP

Set $SNMP::debugging level for Net-SNMP.

See F<SNMP> for more details.

=item MibDirs

Array ref to list of directories in which to look for MIBs.  Note this will
be in addition to the ones setup in snmp.conf at the system level.

(default use net-snmp settings only)

=item RetryNoSuch

When using SNMP Version 1, try reading values even if they come back as "no
such variable in this MIB".  Set to false if so desired.  This feature lets
you read SNMPv2 data from an SNMP version 1 connection, and should probably
be left on.

(default 1, which means "on")

=item Session

SNMP::Session object to use instead of connecting on own.

(default creates session automatically)

=item Offline

Causes SNMP::Info to avoid network activity and return data only from its
cache. If you ask for something not in the cache, an error is thrown.  See
also the C<cache()> and C<offline()> methods.

(default 0, which means "online")

=item Cache

Pass in a HashRef to prime the cache of retrieved data. Useful for creating an
instance in C<Offline> mode from a previously dumped cache. See also the
C<cache()> method to retrieve a cache after running actual queries.

=item OTHER

All other arguments are passed to SNMP::Session.

See SNMP::Session for a list of other possible arguments.

=back

A Note about the wrong Community string or wrong SNMP Version:

If a connection is using the wrong community string or the wrong SNMP version,
the creation of the object will not fail.  The device still answers the call
on the SNMP port, but will not return information.  Check the error() method
after you create the device object to see if there was a problem in
connecting.

A note about SNMP Versions :

Some older devices don't support SNMP version 2, and will not return anything
when a connection under Version 2 is attempted.

Some newer devices will support Version 1, but will not return all the data
they might have if you had connected under Version 1.

When trying to get info from a new device, you may have to try version 2 and
then fallback to version 1.

=cut

sub new {

    # 构造函数 - 创建新的SNMP::Info对象
    # 初始化对象并建立SNMP连接
    my $proto     = shift;
    my $class     = ref($proto) || $proto;
    my %args      = ( ref $_[0] ? %{ $_[0] } : @_ );
    my %sess_args = %args;
    my $new_obj   = {};
    bless $new_obj, $class;

    $new_obj->{class} = $class;

    # 加载所有子类数据结构的引用
    # 通过符号引用访问类变量，这些变量包含MIB定义、全局变量、函数映射等
    {
        no strict 'refs';                                    ## no critic (ProhibitNoStrict ProhibitProlongedStrictureOverride)
        $new_obj->{init}    = \${ $class . '::INIT' };       # 初始化标志
        $new_obj->{mibs}    = \%{ $class . '::MIBS' };       # MIB定义哈希
        $new_obj->{globals} = \%{ $class . '::GLOBALS' };    # 全局变量哈希
        $new_obj->{funcs}   = \%{ $class . '::FUNCS' };      # 函数映射哈希
        $new_obj->{munge}   = \%{ $class . '::MUNGE' };      # 数据格式化哈希
    }

    # SNMP::Info 特定参数处理
    # 处理调试参数
    if ( defined $args{Debug} ) {
        $new_obj->debug( $args{Debug} );
        delete $sess_args{Debug};
    }
    else {
        $new_obj->debug( defined $DEBUG ? $DEBUG : 0 );
    }

    # 设置SNMP调试级别
    if ( defined $args{DebugSNMP} ) {
        $SNMP::debugging = $args{DebugSNMP};
        delete $sess_args{DebugSNMP};
    }

    # 自动指定设备类型
    # 如果启用，将自动检测设备类型并返回相应的子类对象
    my $auto_specific = 0;
    if ( defined $args{AutoSpecify} ) {
        $auto_specific = $args{AutoSpecify} || 0;
        delete $sess_args{AutoSpecify};
    }

    # 批量操作参数设置
    # 设置SNMP批量操作的重试次数
    if ( defined $args{BulkRepeaters} ) {
        $new_obj->{BulkRepeaters} = $args{BulkRepeaters};
        delete $sess_args{BulkRepeaters};
    }

    # 设置是否使用批量遍历
    if ( defined $args{BulkWalk} ) {
        $new_obj->{BulkWalk} = $args{BulkWalk};
        delete $sess_args{BulkWalk};
    }

    # 环路检测设置
    # 用于检测SNMP查询中的环路
    if ( defined $args{LoopDetect} ) {
        $new_obj->{LoopDetect} = $args{LoopDetect};
        delete $sess_args{LoopDetect};
    }

    # 忽略NetSNMP配置文件
    # 是否忽略系统的NetSNMP配置文件
    if ( defined $args{IgnoreNetSNMPConf} ) {
        $new_obj->{IgnoreNetSNMPConf} = $args{IgnoreNetSNMPConf} || 0;
        delete $sess_args{IgnoreNetSNMPConf};
    }

    # 离线模式设置
    # 在离线模式下，不会实际连接设备，而是使用缓存数据
    if ( defined $args{Offline} ) {
        $new_obj->{Offline} = $args{Offline} || 0;
        delete $sess_args{Offline};
    }

    # 缓存设置
    # 如果提供了缓存数据，则加载到对象中
    if ( defined $args{Cache} and ref {} eq ref $args{Cache} ) {
        $new_obj->{$_} = $args{Cache}->{$_} for keys %{ $args{Cache} };
        delete $sess_args{Cache};
    }

    # 会话对象和大整数处理
    # 如果提供了现有会话，则使用它；否则创建新会话
    my $sess = undef;
    if ( defined $args{Session} ) {
        $sess = $args{Session};
        delete $sess_args{Session};
    }

    # 设置大整数处理模式
    if ( defined $args{BigInt} ) {
        $BIGINT = $args{BigInt};
        delete $sess_args{BigInt};
    }

    # MIB目录设置
    # 设置MIB文件搜索目录
    if ( defined $args{MibDirs} ) {
        $new_obj->{mibdirs} = $args{MibDirs};
        delete $sess_args{MibDirs};
    }

    # 为IPv6主机设置传输协议
    # 解析目标主机地址，处理IPv6地址
    if ( defined $sess_args{DestHost} ) {
        $sess_args{DestHost} = resolve_desthost( $sess_args{DestHost} );
    }

    # 设置重试参数
    $new_obj->{nosuch} = $args{RetryNoSuch} || $NOSUCH;

# 调试信息 - 包含明文社区字符串，需要时启用
#if ($args{Debug}) {
#    use Data::Dumper;
#    print "SNMP::Info::new sess_args for SNMP::Session : ", Dumper(\%sess_args);
#}

    # 如果未完成则初始化MIB
    # 确保MIB数据已加载到内存中
    my $init_ref = $new_obj->{init};
    unless ( defined $$init_ref and $$init_ref ) {
        $new_obj->init();
        $$init_ref = 1;
    }

    # 除非提供了开放会话，否则连接到设备
    # 创建新的SNMP会话对象
    $sess = SNMP::Session->new(
        'UseEnums' => 1,
        %sess_args, 'RetryNoSuch' => $new_obj->{nosuch}
    ) unless defined $sess;

    # 未创建会话对象
    # 如果会话创建完全失败，抛出错误
    unless ( defined $sess ) {
        $new_obj->error_throw(
            "SNMP::Info::new() Net-SNMP session creation failed completely.");
        return $new_obj;
    }

    # 会话对象已创建但SNMP连接失败
    # 检查会话是否有错误信息
    if ( $sess->{ErrorStr} ) {
        my $sess_err = $sess->{ErrorStr} || 'no specific error';
        $new_obj->error_throw(
            "SNMP::Info::new() Net-SNMP session creation failed: $sess_err");
        return $new_obj;
    }

    # 保存参数供后续使用
    # 将会话对象和参数保存到对象中
    $new_obj->{store} ||= {};
    $new_obj->{sess}     = $sess;
    $new_obj->{args}     = \%args;
    $new_obj->{snmp_ver} = $sess->{Version} || $args{Version} || 2;
    $new_obj->{snmp_comm}
        = $sess->{Community} || $args{Community} || 'public';
    $new_obj->{snmp_user} = $sess->{SecName} || $args{SecName} || 'initial';

    # 根据自动指定设置返回对象
    # 如果启用了自动指定，则尝试检测设备类型并返回相应的子类对象
    my $info = $auto_specific ? $new_obj->specify() : $new_obj;

    # 调试信息 - 显示方法解析顺序
    # 在调试模式下显示类的方法解析顺序
    if ( defined $info and ( $info->debug() > 1 ) ) {
        require mro;
        print STDERR ( ref $info ) . " has resolution order: \n";
        print STDERR "  $_\n" foreach @{ mro::get_linear_isa( ref $info ) };
    }

    return $info;
}

=item update()

Replace the existing session with a new one with updated values,
without re-identifying the device.  The only supported changes are
to Community or Context.

Clears the object cache.

This is useful, e.g., when a device supports multiple contexts
(via changes to the Community string, or via the SNMPv3 Context
parameter), but a context that you want to access does not support
the objects (e.g., C<sysObjectID>, C<sysDescr>) that we use to identify
the device.

=cut

sub update {

    # 更新方法 - 用新值替换现有会话，无需重新识别设备
    # 用于更新SNMP连接参数（如社区字符串、上下文等）
    my $obj         = shift;
    my %update_args = @_;
    my %sess_args   = ( %{ $obj->{args} }, %update_args );

    # 静默地只更新"正确的"参数
    # 删除不应该在会话更新中修改的参数
    delete $sess_args{Debug};
    delete $sess_args{DebugSNMP};
    delete $sess_args{AutoSpecify};
    delete $sess_args{BulkRepeaters};
    delete $sess_args{BulkWalk};
    delete $sess_args{LoopDetect};
    delete $sess_args{IgnoreNetSNMPConf};
    delete $sess_args{BigInt};
    delete $sess_args{MibDirs};

    # 创建新的SNMP会话
    # 使用更新后的参数创建新的SNMP会话对象
    my $sess = SNMP::Session->new(
        'UseEnums' => 1,
        %sess_args, 'RetryNoSuch' => $obj->{nosuch}
    );
    unless ( defined $sess ) {
        $obj->error_throw(
            "SNMP::Info::update() Failed to Create new Session. ");
        return;
    }

    # 会话对象已创建但SNMP连接失败
    # 检查新会话是否有错误
    my $sess_err = $sess->{ErrorStr} || '';
    if ($sess_err) {
        $obj->error_throw(
            "SNMP::Info::update() Net-SNMP session creation failed. $sess_err"
        );
        return;
    }

    # 清除缓存并设置新会话
    # 清除旧缓存数据并设置新的会话对象
    $obj->clear_cache();
    return $obj->session($sess);
}

=back

=head2 Data is Cached

Methods and subroutines requesting data from a device will only load the data
once, and then return cached versions of that data.

Run $info->load_METHOD() where method is something like 'i_name' to reload
data from a method.

Run $info->clear_cache() to clear the cache to allow reload of both globals
and table methods.

The cache can be retrieved or set using the $info->cache() method. This works
together with the C<Offline> option.

=head2 Object Scalar Methods

These are for package related data, not directly supplied
from SNMP.

=over

=item $info->clear_cache()

Clears the cached data.  This includes GLOBALS data and TABLE METHOD data.

=cut

sub clear_cache {

    # 清除缓存方法 - 清除所有缓存数据
    # 包括全局变量缓存和表方法缓存
    my $self = shift;

    # 在调试模式下输出清除缓存的信息
    print "SNMP::Info::clear_cache() - Cache Cleared.\n" if $self->debug();

    # 清除缓存的全局值和表方法的缓存标志
    # 删除所有以下划线开头的键，这些是缓存数据
    foreach my $key ( keys %$self ) {
        next unless defined $key;
        next unless $key =~ /^_/;
        delete $self->{$key};
    }

    # 清除表的存储
    # 重置存储哈希为空哈希
    return $self->store( {} );

}

=item $info->debug(1)

Returns current debug status, and optionally toggles debugging info for this
object.

=cut

sub debug {

    # 调试方法 - 返回当前调试状态，可选择切换调试信息
    # 用于控制SNMP::Info对象的调试输出级别
    my $self  = shift;
    my $debug = shift;

    # 如果提供了调试级别参数，则设置调试级别
    if ( defined $debug ) {
        $self->{debug} = $debug;
    }

    # 返回当前调试级别
    return $self->{debug};
}

=item $info->offline([1|0])

Returns if offline mode is currently turned on for this object.

Optionally sets the Offline parameter.

=cut

sub offline {

    # 离线模式方法 - 返回当前离线模式状态，可选择设置离线参数
    # 在离线模式下，对象不会实际连接设备，而是使用缓存数据
    my $self = shift;
    my $ol   = shift;

    # 如果提供了离线模式参数，则设置离线模式
    if ( defined $ol ) {
        $self->{Offline} = $ol;
    }

    # 返回当前离线模式状态
    return $self->{Offline};
}

=item $info->cache([new_cache])

Returns a HashRef of all cached data in this object. There will be a C<store>
key for table data and then one key for each leaf.

Optionally sets the cache parameters if passed a HashRef.

=cut

sub cache {

    # 缓存方法 - 返回所有缓存数据的哈希引用，可选择设置缓存参数
    # 用于获取或设置对象的缓存数据
    my $self = shift;
    my $data = shift;

    # 如果提供了哈希引用数据，则设置缓存
    # 将提供的缓存数据复制到对象中
    if ( defined $data and ref {} eq ref $data ) {
        $self->{$_} = $data->{$_} for keys %$data;
    }

    # 构建缓存哈希，包含存储和所有以下划线开头的键
    # 收集所有缓存数据（以下划线开头的键和存储数据）
    my $cache = { store => $self->{store} };
    foreach my $key ( keys %$self ) {
        next unless defined $key;
        next unless $key =~ /^_/;
        $cache->{$key} = $self->{$key};
    }
    return $cache;
}

=item $info->bulkwalk([1|0])

Returns if bulkwalk is currently turned on for this object.

Optionally sets the bulkwalk parameter.

=cut

sub bulkwalk {

    # 批量遍历方法 - 返回当前批量遍历状态，可选择设置批量遍历参数
    # 控制是否使用SNMP批量操作来获取数据，提高效率
    my $self = shift;
    my $bw   = shift;

    # 如果提供了批量遍历参数，则设置批量遍历模式
    if ( defined $bw ) {
        $self->{BulkWalk} = $bw;
    }

    # 返回当前批量遍历状态
    return $self->{BulkWalk};
}

=item $info->loopdetect([1|0])

Returns if loopdetect is currently turned on for this object.

Optionally sets the loopdetect parameter.

=cut

sub loopdetect {

    # 环路检测方法 - 返回当前环路检测状态，可选择设置环路检测参数
    # 用于检测SNMP查询中的环路，防止无限循环
    my $self = shift;
    my $ld   = shift;

    # 如果提供了环路检测参数，则设置环路检测模式
    if ( defined $ld ) {
        $self->{LoopDetect} = $ld;
    }

    # 返回当前环路检测状态
    return $self->{LoopDetect};
}

=item $info->device_type()

Returns the Subclass name for this device.  C<SNMP::Info> is returned if no
more specific class is available.

First the device is checked for Layer 3 support and a specific subclass,
then Layer 2 support and subclasses are checked.

This means that Layer 2 / 3  switches and routers will fall under the
SNMP::Info::Layer3 subclasses.

If the device still can be connected to via SNMP::Info, then
SNMP::Info is returned.

=cut

sub device_type {

    # 设备类型方法 - 返回设备的子类名称
    # 通过分析设备的sysServices、sysDescr和sysObjectID来确定设备类型
    my $info = shift;

    # 默认返回基础SNMP::Info类
    my $objtype = "SNMP::Info";

    # 获取设备的网络层支持信息（sysServices）
    my $layers = $info->layers() || '00000000';

    # 获取设备描述信息（sysDescr）并清理换行符
    my $desc = $info->description() || 'undef';
    $desc =~ s/[\r\n\l]+/ /g;

    # 某些设备不实现sysServices，但返回描述信息
    # 在这种情况下，记录警告并继续
    if ( $layers eq '00000000' ) {
        if ( $desc ne 'undef' ) {
            carp(
                "Device doesn't implement sysServices but did return sysDescr. Might give unexpected results.\n"
            ) if $info->debug();
        }
        else {
            # 没有sysServices，也没有sysDescr
            return;
        }
    }

    # 获取设备的sysObjectID
    my $id   = $info->id() || 'undef';
    my $soid = $id;

    # 如果无法使用sysDescr正则表达式确定，则用于通用回退到设备类的哈希
    # 这个哈希映射了sysObjectID的企业标识符到对应的设备类
    # 企业标识符是sysObjectID的前缀，用于识别设备制造商
    my %l3sysoidmap = (
        9     => 'SNMP::Info::Layer3::CiscoSwitch',
        11    => 'SNMP::Info::Layer2::HP',
        18    => 'SNMP::Info::Layer3::BayRS',
        42    => 'SNMP::Info::Layer3::Sun',
        43    => 'SNMP::Info::Layer2::3Com',
        45    => 'SNMP::Info::Layer2::Baystack',
        96    => 'SNMP::Info::Layer3::Whiterabbit',
        171   => 'SNMP::Info::Layer3::DLink',
        207   => 'SNMP::Info::Layer2::Allied',
        244   => 'SNMP::Info::Layer3::Lantronix',
        311   => 'SNMP::Info::Layer3::Microsoft',
        664   => 'SNMP::Info::Layer2::Adtran',
        674   => 'SNMP::Info::Layer3::Dell',
        1588  => 'SNMP::Info::Layer3::Foundry',
        1872  => 'SNMP::Info::Layer3::AlteonAD',
        1890  => 'SNMP::Info::Layer3::Redlion',
        1916  => 'SNMP::Info::Layer3::Extreme',
        1991  => 'SNMP::Info::Layer3::Foundry',
        2011  => 'SNMP::Info::Layer3::Huawei',
        2021  => 'SNMP::Info::Layer3::NetSNMP',
        2272  => 'SNMP::Info::Layer3::Passport',
        2620  => 'SNMP::Info::Layer3::CheckPoint',
        2636  => 'SNMP::Info::Layer3::Juniper',
        2925  => 'SNMP::Info::Layer1::Cyclades',
        3076  => 'SNMP::Info::Layer3::Altiga',
        3224  => 'SNMP::Info::Layer3::Netscreen',
        3375  => 'SNMP::Info::Layer3::F5',
        3417  => 'SNMP::Info::Layer3::BlueCoatSG',
        3717  => 'SNMP::Info::Layer3::Genua',
        4413  => 'SNMP::Info::Layer2::Ubiquiti',
        4526  => 'SNMP::Info::Layer2::Netgear',
        4874  => 'SNMP::Info::Layer3::ERX',
        5624  => 'SNMP::Info::Layer3::Enterasys',
        6027  => 'SNMP::Info::Layer3::Force10',
        6141  => 'SNMP::Info::Layer3::Ciena',
        6486  => 'SNMP::Info::Layer3::AlcatelLucent',
        6527  => 'SNMP::Info::Layer3::Timetra',
        6876  => 'SNMP::Info::Layer3::VMware',
        8072  => 'SNMP::Info::Layer3::NetSNMP',
        9303  => 'SNMP::Info::Layer3::PacketFront',
        10002 => 'SNMP::Info::Layer2::Ubiquiti',
        10418 => 'SNMP::Info::Layer1::Cyclades',
        11256 => 'SNMP::Info::Layer7::Stormshield',
        12325 => 'SNMP::Info::Layer3::Pf',
        12356 => 'SNMP::Info::Layer3::Fortinet',
        13191 => 'SNMP::Info::Layer3::OneAccess',
        14179 => 'SNMP::Info::Layer2::Airespace',
        14525 => 'SNMP::Info::Layer2::Trapeze',
        14823 => 'SNMP::Info::Layer3::Aruba',
        14988 => 'SNMP::Info::Layer3::Mikrotik',
        17163 => 'SNMP::Info::Layer3::Steelhead',
        19046 => 'SNMP::Info::Layer3::Lenovo',
        21091 => 'SNMP::Info::Layer2::Exinda',
        23867 => 'SNMP::Info::Layer3::SilverPeak',
        25461 => 'SNMP::Info::Layer3::PaloAlto',
        25506 => 'SNMP::Info::Layer3::H3C',
        26543 => 'SNMP::Info::Layer3::IBMGbTor',
        26928 => 'SNMP::Info::Layer2::Aerohive',
        29671 => 'SNMP::Info::Layer3::Meraki',
        30065 => 'SNMP::Info::Layer3::Arista',
        30803 => 'SNMP::Info::Layer3::VyOS',
        35098 => 'SNMP::Info::Layer3::Pica8',
        40310 => 'SNMP::Info::Layer3::Cumulus',
        41112 => 'SNMP::Info::Layer2::Ubiquiti',
        44641 => 'SNMP::Info::Layer3::VyOS',
        46242 => 'SNMP::Info::Layer3::Netonix',
        47196 => 'SNMP::Info::Layer3::ArubaCX',
        48690 => 'SNMP::Info::Layer3::Teltonika',
    );

    my %l2sysoidmap = (
        9     => 'SNMP::Info::Layer2::Cisco',
        11    => 'SNMP::Info::Layer2::HP',
        43    => 'SNMP::Info::Layer2::3Com',
        45    => 'SNMP::Info::Layer2::Baystack',
        96    => 'SNMP::Info::Layer3::Whiterabbit',
        171   => 'SNMP::Info::Layer3::DLink',
        207   => 'SNMP::Info::Layer2::Allied',
        248   => 'SNMP::Info::Layer2::Hirschmann',
        266   => 'SNMP::Info::Layer2::Nexans',
        664   => 'SNMP::Info::Layer2::Adtran',
        674   => 'SNMP::Info::Layer3::Dell',
        1872  => 'SNMP::Info::Layer3::AlteonAD',
        1890  => 'SNMP::Info::Layer3::Redlion',
        1916  => 'SNMP::Info::Layer3::Extreme',
        1991  => 'SNMP::Info::Layer3::Foundry',
        2011  => 'SNMP::Info::Layer3::Huawei',
        2272  => 'SNMP::Info::Layer3::Passport',
        2925  => 'SNMP::Info::Layer1::Cyclades',
        3224  => 'SNMP::Info::Layer3::Netscreen',
        3375  => 'SNMP::Info::Layer3::F5',
        4526  => 'SNMP::Info::Layer2::Netgear',
        5624  => 'SNMP::Info::Layer3::Enterasys',
        6141  => 'SNMP::Info::Layer3::Ciena',
        6486  => 'SNMP::Info::Layer3::AlcatelLucent',
        9303  => 'SNMP::Info::Layer3::PacketFront',
        10418 => 'SNMP::Info::Layer1::Cyclades',
        11898 => 'SNMP::Info::Layer2::Orinoco',
        13458 => 'SNMP::Info::Layer2::Atmedia',
        14179 => 'SNMP::Info::Layer2::Airespace',
        14525 => 'SNMP::Info::Layer2::Trapeze',
        14823 => 'SNMP::Info::Layer3::Aruba',
        17163 => 'SNMP::Info::Layer3::Steelhead',
        20540 => 'SNMP::Info::Layer2::Sixnet',
        21091 => 'SNMP::Info::Layer2::Exinda',
        26543 => 'SNMP::Info::Layer3::IBMGbTor',
        26928 => 'SNMP::Info::Layer2::Aerohive',
        46242 => 'SNMP::Info::Layer3::Netonix',
        47196 => 'SNMP::Info::Layer3::ArubaCX',
        48690 => 'SNMP::Info::Layer3::Teltonika',
    );

    my %l1sysoidmap = (
        2925  => 'SNMP::Info::Layer1::Cyclades',
        10418 => 'SNMP::Info::Layer1::Cyclades',
    );

    my %l7sysoidmap = (
        318   => 'SNMP::Info::Layer7::APC',
        476   => 'SNMP::Info::Layer7::Liebert',
        5951  => 'SNMP::Info::Layer7::Netscaler',
        9694  => 'SNMP::Info::Layer7::Arbor',
        11256 => 'SNMP::Info::Layer7::Stormshield',
        12532 => 'SNMP::Info::Layer7::Neoteris',
        14525 => 'SNMP::Info::Layer2::Trapeze',
        21796 => 'SNMP::Info::Layer7::HWGroup',
        26866 => 'SNMP::Info::Layer7::Gigamon',
    );

    # 仅获取企业编号用于通用映射
    $id = $1 if ( defined($id) && $id =~ /^\.1\.3\.6\.1\.4\.1\.(\d+)/ );

    if ( $info->debug() ) {
        print "SNMP::Info $VERSION\n";
        print
            "SNMP::Info::device_type() layers:$layers id:$id sysDescr:\"$desc\"\n";
    }

    # 支持第3层
    #   (usually has layer2 as well, so we check for 3 first)
    if ( $info->has_layer(3) ) {
        $objtype = 'SNMP::Info::Layer3';

        # 设备类型覆盖

        return $objtype unless ( defined $desc and length($desc) );

        $objtype = 'SNMP::Info::Layer3::C1300'
            if $desc =~ /Catalyst 1300 Series Managed Switch/;
        $objtype = 'SNMP::Info::Layer3::C3550' if $desc =~ /(C3550|C3560)/;
        $objtype = 'SNMP::Info::Layer3::C4000' if $desc =~ /Catalyst 4[05]00/;
        $objtype = 'SNMP::Info::Layer3::Foundry' if $desc =~ /foundry/i;
        $objtype = 'SNMP::Info::Layer3::ERX'     if $desc =~ /erx/i;

        # Aironet - older non-IOS
        $objtype = 'SNMP::Info::Layer3::Aironet'
            if ($desc =~ /Cisco/
            and $desc =~ /\D(CAP340|AP340|CAP350|350|1200)\D/ );
        $objtype = 'SNMP::Info::Layer3::Aironet'
            if ( $desc =~ /Aironet/ and $desc =~ /\D(AP4800)\D/ );

        # 覆盖语音网关设备(VG350)显示为Aironet的情况
        $objtype = 'SNMP::Info::Layer3::Cisco' if $desc =~ /VG350/;

        # Cat6k with older SUPs (hybrid CatOS/IOS?)
        $objtype = 'SNMP::Info::Layer3::C6500' if $desc =~ /(c6sup2|c6sup1)/;

        # Cat6k with Sup720, Sup720 or Sup2T (and Sup2 running native IOS?)
        $objtype = 'SNMP::Info::Layer3::C6500'
            if $desc =~ /(s72033_rp|s3223_rp|s32p3_rp|s222_rp|s2t54)/;

        # Next one untested. Reported working by DA
        $objtype = 'SNMP::Info::Layer3::C6500'
            if ( $desc =~ /cisco/i and $desc =~ /3750/ );

        # IOS 15.x on Catalyst 3850
        $objtype = 'SNMP::Info::Layer3::C6500'
            if ( $desc =~ /cisco/i and $desc =~ /CAT3K/ );

        #   Cisco 2970
        $objtype = 'SNMP::Info::Layer3::C6500'
            if ( $desc =~ /(C2970|C2960)/ );

        #   Cisco 3400 w/ Layer3 capable image
        $objtype = 'SNMP::Info::Layer3::C3550'
            if ( $desc =~ /(ME340x)/ );

        # 各种Cisco刀片交换机，CBS30x0和CBS31x0型号
        $objtype = 'SNMP::Info::Layer3::C6500'
            if ( $desc =~ /cisco/i and $desc =~ /CBS3[0-9A-Za-z]{3}/ );

        # Cisco Nexus running NX-OS
        $objtype = 'SNMP::Info::Layer3::Nexus'
            if ( $desc =~ /^Cisco\s+NX-OS/ );

        # HP, older ProCurve models (1600, 2400, 2424m, 4000, 8000)
        $objtype = 'SNMP::Info::Layer2::HP4000'
            if $desc =~ /\b(J4093A|J4110A|J4120A|J4121A|J4122A|J4122B)\b/;

        # HP, Foundry OEM
        $objtype = 'SNMP::Info::Layer3::HP9300'
            if $desc =~ /\b(J4874A|J4138A|J4139A|J4840A|J4841A)\b/;

        # Nortel ERS (Passport) 1600 Series < version 2.1
        $objtype = 'SNMP::Info::Layer3::N1600'
            if $desc =~ /(Passport|Ethernet\s+Routing\s+Switch)-16/i;

        #  ERS - BayStack Numbered
        $objtype = 'SNMP::Info::Layer2::Baystack'
            if ( $desc
            =~ /^(BayStack|Ethernet\s+Routing\s+Switch)\s[2345](\d){2,3}/i );

        # Nortel Contivity
        $objtype = 'SNMP::Info::Layer3::Contivity'
            if $desc =~ /(\bCES\b|\bNVR\sV\d)/
            and ( !defined $id or !defined $l3sysoidmap{$id} );

        # SonicWALL
        $objtype = 'SNMP::Info::Layer3::SonicWALL' if $desc =~ /SonicWALL/i;

        # Allied Telesis第2层管理交换机。它们报告具有L3支持
        $objtype = 'SNMP::Info::Layer2::Allied'
            if ( $desc =~ /Allied.*AT-80\d{2}\S*/i );

        # Cisco ASA，报告第3层功能的新版本
        # version >= 8.2 are known to do this
        $objtype = 'SNMP::Info::Layer3::CiscoASA'
            if ( $desc =~ /Cisco Adaptive Security Appliance/i );

        # Cisco FTD包含作为lina进程运行的ASA
        $objtype = 'SNMP::Info::Layer3::CiscoASA'
            if ( $desc =~ /Cisco Firepower Threat Defense/i );

        # Cisco FWSM
        $objtype = 'SNMP::Info::Layer3::CiscoFWSM'
            if ( $desc =~ /Cisco Firewall Services Module/i );

        #   Cisco Small Business (300 500) series override
        #   This is for enterprises(1).cisco(9).otherEnterprises(6).ciscosb(1)
        $objtype = 'SNMP::Info::Layer2::CiscoSB'
            if ( $soid =~ /^\.?1\.3\.6\.1\.4\.1\.9\.6\.1/ );

        # Extreme WiNG APs (formerly Motorola)
        $objtype = 'SNMP::Info::Layer3::ExtremeWing'
            if ( $soid =~ /^\.?1\.3\.6\.1\.4\.1\.388\.50/ );

        # Avaya安全路由器
        $objtype = 'SNMP::Info::Layer3::Tasman'
            if ( $desc =~ /^(avaya|nortel)\s+(SR|secure\srouter)\s+\d{4}/i );

        # HP Virtual Connect blade switches
        $objtype = 'SNMP::Info::Layer2::HPVC'
            if ( $desc =~ /HP\sVC\s/ );

        # Aironet - IOS
        # 从IOS 15开始，Aironet报告sysServices 6，即使
        # 它仍然是相同的第2层接入点。
        $objtype = 'SNMP::Info::Layer2::Aironet'
            if ( $desc
            =~ /\b(C1100|C1130|C1140|AP1200|C350|C1200|C1240|C1250|C2700|C3700)\b/
            and $desc =~ /\bIOS\b/ );

        # Airespace (WLC) 模块
        $objtype = 'SNMP::Info::Layer2::Airespace'
            if ( $desc =~ /^Cisco Controller$/ );

        #Nortel 2270
        $objtype = 'SNMP::Info::Layer2::N2270'
            if (
            $desc =~ /Nortel\s+(Networks\s+)??WLAN\s+-\s+Security\s+Switch/ );

        # Nortel (Trapeze) WSS 2300系列
        $objtype = 'SNMP::Info::Layer2::NWSS2300'
            if ( $desc
            =~ /^(Nortel\s)??Wireless\sSecurity\sSwitch\s23[568][012]\b/ );

        # Siemens Simatic Scalance
        # Scalance稍后会覆盖层，
        # so if we don't add it here (layer3) and at other
        # it would flip/flop between those
        $objtype = 'SNMP::Info::Layer3::Scalance'
            if ( $soid =~ /\.1\.3\.6\.1\.4\.1\.4329\.6\.1\.2/i );

        # Aruba无线交换机 (issue #403)
        $objtype = 'SNMP::Info::Layer3::Aruba'
            if ( $desc =~ /ArubaOS/ );

        # Teltonika RUT9xx系列
        $objtype = 'SNMP::Info::Layer3::Teltonika'
            if ( $desc =~ /\bTeltonika.*RUT9\d{2}\b/ );

        # Riverbed Steelfusion
        $objtype = 'SNMP::Info::Layer3::SteelheadEx'
            if ( $soid =~ /\.1\.3\.6\.1\.4\.1\.17163\.1\.51/i );
        $objtype = 'SNMP::Info::Layer3::Steelfusion'
            if ( $soid =~ /\.1\.3\.6\.1\.4\.1\.17163\.1\.52/i );

        # Whiterabbit时序
        $objtype = 'SNMP::Info::Layer3::Whiterabbit'
            if ( $soid =~ /\.1\.3\.6\.1\.4\.1\.96\.100\.1000/i );

        # Broadcom边缘交换机
        $objtype = 'SNMP::Info::Layer3::EdgeSwitch'
            if ( $desc =~ /^EFOS/ and $soid =~ /\.1\.3\.6\.1\.4\.1\.4413/i );

        # Generic device classification based upon sysObjectID
        if (    ( $objtype eq 'SNMP::Info::Layer3' )
            and ( defined($id) )
            and ( exists( $l3sysoidmap{$id} ) ) )
        {
            $objtype = $l3sysoidmap{$id};
        }

        # 支持第2层
    }
    elsif ( $info->has_layer(2) ) {
        $objtype = 'SNMP::Info::Layer2';

        return $objtype unless ( defined $desc and $desc !~ /^\s*$/ );

        # 设备类型覆盖

        # Bay Hub (需要在这里进行层覆盖)
        $objtype = 'SNMP::Info::Layer1::Bayhub'
            if ( $desc =~ /\bNMM.*Agent/ );
        $objtype = 'SNMP::Info::Layer1::Bayhub'
            if ( $desc =~ /\bBay\s*Stack.*Hub/i );

        #  Synoptics Hub (Needed here for layers override)
        #  This will override Bay Hub only for specific devices supported
        #  by this class
        $objtype = 'SNMP::Info::Layer1::S3000'
            if ( $desc =~ /\bNMM\s+(281|3000|3030)/i );

        #   Catalyst 1900 series override
        $objtype = 'SNMP::Info::Layer2::C1900'
            if ( $desc =~ /catalyst/i and $desc =~ /\D19\d{2}/ );

        #   Catalyst 2900 and 3500XL (IOS) series override
        $objtype = 'SNMP::Info::Layer2::C2900'
            if ( $desc =~ /(C2900XL|C2950|C3500XL|C2940|CGESM|CIGESM)/i );

        #   Catalyst WS-C series override 2926,4k,5k,6k in Hybrid
        $objtype = 'SNMP::Info::Layer2::Catalyst' if ( $desc =~ /WS-C\d{4}/ );

        #   Catalyst 3550 / 3548 Layer2 only switches
        #   Cisco 3400 w/ MetroBase Image
        $objtype = 'SNMP::Info::Layer3::C3550'
            if ( $desc =~ /(C3550|ME340x)/ );

        # Cisco刀片交换机，仅L2的CBS30x0和CBS31x0型号
        $objtype = 'SNMP::Info::Layer3::C6500'
            if ( $desc =~ /cisco/i and $desc =~ /CBS3[0-9A-Za-z]{3}/ );

        #   Cisco 2970
        $objtype = 'SNMP::Info::Layer3::C6500'
            if ( $desc =~ /(C2970|C2960)/ );

        #   Cisco Small Business (300 500) series override
        #   This is for enterprises(1).cisco(9).otherEnterprises(6).ciscosb(1)
        $objtype = 'SNMP::Info::Layer2::CiscoSB'
            if ( $soid =~ /^\.1\.3\.6\.1\.4\.1\.9\.6\.1/ );

        # HP, older ProCurve models (1600, 2400, 2424m, 4000, 8000)
        $objtype = 'SNMP::Info::Layer2::HP4000'
            if $desc =~ /\b(J4093A|J4110A|J4120A|J4121A|J4122A|J4122B)\b/;

        # HP, Foundry OEM
        $objtype = 'SNMP::Info::Layer3::HP9300'
            if $desc =~ /\b(J4874A|J4138A|J4139A|J4840A|J4841A)\b/;

        # IBM BladeCenter 4-Port GB Ethernet Switch Module
        $objtype = 'SNMP::Info::Layer3::Dell'
            if ( $desc =~ /^IBM Gigabit Ethernet Switch Module$/ );

        # Linksys 2024/2048
        $objtype = 'SNMP::Info::Layer3::Dell'
            if ( $desc
            =~ /^(24|48)-Port 10\/100\/1000 Gigabit Switch (with |w\/)WebView$/
            );

        #  Centillion ATM
        $objtype = 'SNMP::Info::Layer2::Centillion' if ( $desc =~ /MCP/ );

        #  BPS
        $objtype = 'SNMP::Info::Layer2::Baystack'
            if ( $desc =~ /Business\sPolicy\sSwitch/i );

        #  BayStack Numbered
        $objtype = 'SNMP::Info::Layer2::Baystack'
            if ( $desc
            =~ /^(BayStack|Ethernet\s+(Routing\s+)??Switch)\s[2345](\d){2,3}/i
            );

        # Kentrox DataSMART DSU/CSU
        $objtype = 'SNMP::Info::Layer2::Kentrox'
            if ( $desc =~ /^DataSMART/i );

        #  Nortel Business Ethernet Switch
        $objtype = 'SNMP::Info::Layer2::Baystack'
            if ( $desc =~ /^Business Ethernet Switch\s[12]\d\d/i );

        #  Nortel AP 222X
        $objtype = 'SNMP::Info::Layer2::NAP222x'
            if ( $desc =~ /Access\s+Point\s+222/ );

        #  Orinoco
        $objtype = 'SNMP::Info::Layer2::Orinoco'
            if ( $desc =~ /(AP-\d{3}|WavePOINT)/ );

        #  Aironet - IOS
        $objtype = 'SNMP::Info::Layer2::Aironet'
            if (
            $desc =~ /\b(C1100|C1130|C1140|AP1200|C350|C1200|C1240|C1250)\b/
            and $desc =~ /\bIOS\b/ );

        # Aironet - non IOS
        $objtype = 'SNMP::Info::Layer3::Aironet'
            if ( $desc =~ /Cisco/ and $desc =~ /\D(BR500)\D/ );

        # Airespace (WLC) 模块
        $objtype = 'SNMP::Info::Layer2::Airespace'
            if ( $desc =~ /^Cisco Controller$/ );

        #Nortel 2270
        $objtype = 'SNMP::Info::Layer2::N2270'
            if (
            $desc =~ /Nortel\s+(Networks\s+)??WLAN\s+-\s+Security\s+Switch/ );

        # HP Virtual Connect blade switches
        $objtype = 'SNMP::Info::Layer2::HPVC'
            if ( $desc =~ /HP\sVC\s/ );

        $objtype = 'SNMP::Info::Layer2::ZyXEL_DSLAM'
            if ( $desc =~ /8-port .DSL Module\(Annex .\)/i );

        # 通用DOCSIS电缆调制解调器覆盖
        # 如果sysDescr遵循DOCSIS标准
        $objtype = 'SNMP::Info::DocsisCM'
            if ( $desc
            =~ /<<HW_REV: .*; VENDOR: .*; BOOTR: .*; SW_REV: .*; MODEL: .*>>/i
            );

        # Generic device classification based upon sysObjectID
        if (    ( $objtype eq 'SNMP::Info::Layer2' )
            and ( defined($id) )
            and ( exists( $l2sysoidmap{$id} ) ) )
        {
            $objtype = $l2sysoidmap{$id};
        }

    }
    elsif ( $info->has_layer(1) ) {
        $objtype = 'SNMP::Info::Layer1';

        #  Allied crap-o-hub
        $objtype = 'SNMP::Info::Layer1::Allied' if ( $desc =~ /allied/i );
        $objtype = 'SNMP::Info::Layer1::Asante' if ( $desc =~ /asante/i );

        #  Bay Hub
        $objtype = 'SNMP::Info::Layer1::Bayhub'
            if ( $desc =~ /\bNMM.*Agent/ );
        $objtype = 'SNMP::Info::Layer1::Bayhub'
            if ( $desc =~ /\bBay\s*Stack.*Hub/i );

        #  Synoptics Hub
        #  This will override Bay Hub only for specific devices supported
        #  by this class
        $objtype = 'SNMP::Info::Layer1::S3000'
            if ( $desc =~ /\bNMM\s+(281|3000|3030)/i );

        # Generic device classification based upon sysObjectID
        if (    ( $objtype eq 'SNMP::Info::Layer1' )
            and ( defined($id) )
            and ( exists( $l1sysoidmap{$id} ) ) )
        {
            $objtype = $l1sysoidmap{$id};
        }
    }

    # These devices don't claim to have Layer1-3 but we like em anyways.
    else {
        $objtype = 'SNMP::Info::Layer2::ZyXEL_DSLAM'
            if ( $desc =~ /8-port .DSL Module\(Annex .\)/i );

        # Aruba无线交换机
        $objtype = 'SNMP::Info::Layer3::Aruba'
            if ( $desc =~ /(ArubaOS|AirOS)/ );

        # Alcatel-Lucent品牌的Aruba
        $objtype = 'SNMP::Info::Layer3::Aruba'
            if ( $desc =~ /^AOS-W/ );

        # Cisco PIX
        $objtype = 'SNMP::Info::Layer3::Cisco'
            if ( $desc =~ /Cisco PIX Security Appliance/i );

        # Cisco ASA，不报告第3层功能的旧版本
        $objtype = 'SNMP::Info::Layer3::CiscoASA'
            if ( $desc =~ /Cisco Adaptive Security Appliance/i );

        # HP Virtual Connect blade switches
        $objtype = 'SNMP::Info::Layer2::HPVC'
            if ( $desc =~ /HP\sVC\s/ );

        # Nortel (Trapeze) WSS 2300系列
        $objtype = 'SNMP::Info::Layer2::NWSS2300'
            if ( $desc
            =~ /^(Nortel\s)??Wireless\sSecurity\sSwitch\s23[568][012]\b/ );

        # Cisco IPS，不报告第3层功能的旧版本
        $objtype = 'SNMP::Info::Layer7::CiscoIPS'
            if ( $soid =~ /\.1\.3\.6\.1\.4\.1\.9\.1\.1545/i );

        # Siemens Simatic Scalance
        # Scalance稍后会覆盖层，
        # so if we don't add it here (layer3) and at other
        # it would flip/flop between those
        $objtype = 'SNMP::Info::Layer3::Scalance'
            if ( $soid =~ /\.1\.3\.6\.1\.4\.1\.4329\.6\.1\.2/i );

        # Whiterabbit时序
        $objtype = 'SNMP::Info::Layer3::Whiterabbit'
            if ( $soid =~ /\.1\.3\.6\.1\.4\.1\.96\.100\.1000/i );

        # Teltonika RUT9xx系列
        $objtype = 'SNMP::Info::Layer3::Teltonika'
            if ( $desc =~ /\bTeltonika.*RUT9\d{2}\b/ );

        # Generic device classification based upon sysObjectID
        if ( defined($id) and $objtype eq 'SNMP::Info' ) {
            if ( defined $l3sysoidmap{$id} ) {
                $objtype = $l3sysoidmap{$id};
            }
            elsif ( defined $l2sysoidmap{$id} ) {
                $objtype = $l2sysoidmap{$id};
            }
            elsif ( defined $l7sysoidmap{$id} ) {
                $objtype = $l7sysoidmap{$id};
            }
            elsif ( $info->has_layer(7) ) {
                $objtype = 'SNMP::Info::Layer7';
            }
        }
    }

    return $objtype;
}

=item $info->error(no_clear)

Returns Error message if there is an error, or undef if there is not.

Reading the error will clear the error unless you set the no_clear flag.

=cut

sub error {

    # 错误方法 - 返回错误消息，如果没有错误则返回undef
    # 用于获取和清除对象中的错误信息
    my $self     = shift;
    my $no_clear = shift;
    my $err      = $self->{error};

    # 除非设置了no_clear标志，否则读取错误会清除错误
    # 这允许错误消息被多次读取而不被清除
    $self->{error} = undef unless defined $no_clear and $no_clear;
    return $err;
}

=item $info->has_layer(3)

Returns non-zero if the device has the supplied layer in the OSI Model

Returns if the device doesn't support the layers() call.

=cut

sub has_layer {

    # 层级检查方法 - 如果设备在OSI模型中具有提供的层级则返回非零值
    # 检查设备是否支持指定的网络层（如第2层、第3层等）
    my $self      = shift;
    my $check_for = shift;

    # 获取设备的层级信息
    my $layers = $self->layers();
    return unless defined $layers;
    return unless length($layers);

    # 从层级字符串中提取指定层级的信息
    # 层级字符串是8位二进制数，从右到左表示第1-8层
    return substr( $layers, 8 - $check_for, 1 );
}

=item $info->snmp_comm()

Returns SNMP Community string used in connection.

=cut

sub snmp_comm {

    # SNMP社区字符串方法 - 返回连接中使用的SNMP社区字符串
    # 根据SNMP版本返回相应的认证信息
    my $self = shift;

    # 对于SNMPv3，返回用户名而不是社区字符串
    if ( $self->{snmp_ver} == 3 ) {
        return $self->{snmp_user};
    }
    else {
        # 对于SNMPv1/v2c，返回社区字符串
        return $self->{snmp_comm};
    }
}

=item $info->snmp_ver()

Returns SNMP Version used for this connection

=cut

sub snmp_ver {

    # SNMP版本方法 - 返回此连接使用的SNMP版本
    # 返回当前SNMP连接的版本号（1、2或3）
    my $self = shift;
    return $self->{snmp_ver};
}

=item $info->specify()

Returns an object of a more-specific subclass.

 my $info = new SNMP::Info(...);
 # 返回更具体的对象类型
 my $specific = $info->specify();

Usually this method is called internally from new(AutoSpecify => 1)

See device_type() entry for how a subclass is chosen.

=cut

sub specify {

    # 指定方法 - 返回更具体的子类对象
    # 根据设备类型自动选择最合适的子类
    my $self = shift;

    # 获取设备类型
    my $device_type = $self->device_type();
    unless ( defined $device_type ) {
        $self->error_throw(
            "SNMP::Info::specify() - fatal error: connect failed or missing sysServices and/or sysDescr"
        );
        return $self;
    }

    # 如果设备类型就是基础类，则返回自身
    return $self if $device_type eq 'SNMP::Info';

    # 加载子类
    # 通过eval字符串动态加载设备特定的子类模块
    eval "require $device_type;";    ## no critic
    if ($@) {
        croak "SNMP::Info::specify() Loading $device_type Failed. $@\n";
    }

    # 创建子类对象
    # 使用当前对象的参数和会话创建新的子类对象
    my $args    = $self->args();
    my $session = $self->session();
    my $sub_obj = $device_type->new(
        %$args,
        'Session'     => $session,
        'AutoSpecify' => 0
    );

    # 检查子类对象创建是否成功
    unless ( defined $sub_obj ) {
        $self->error_throw(
            "SNMP::Info::specify() - Could not connect with new class ($device_type)"
        );
        return $self;
    }

    # 调试信息 - 显示类已更改
    $self->debug()
        and print "SNMP::Info::specify() - Changed Class to $device_type.\n";

    return $sub_obj;
}

=item $info->cisco_comm_indexing()

Returns 0.  Is an overridable method used for vlan indexing for
snmp calls on certain Cisco devices.

See L<ftp://ftp.cisco.com/pub/mibs/supportlists/wsc5000/wsc5000-communityIndexing.html>

=cut

sub cisco_comm_indexing {

    # Cisco社区索引方法 - 返回0，是可重写的方法，用于某些Cisco设备的VLAN索引
    # 某些Cisco设备使用VLAN索引而不是接口索引，此方法用于处理这种情况
    # 默认返回0表示使用标准接口索引，子类可以重写此方法返回1来使用VLAN索引
    return 0;
}

=back

=head2 GLOBALS (Scalar Methods)

These are methods to return scalar data from RFC1213.

Some subset of these is probably available for any network device that speaks
SNMP.

=over

=item $info->uptime()

Uptime in hundredths of seconds since device became available.

(C<sysUpTime>)

=item $info->contact()

(C<sysContact>)

=item $info->name()

(C<sysName>)

=item $info->location()

(C<sysLocation>)

=item $info->layers()

This returns a binary encoded string where each
digit represents a layer of the OSI model served
by the device.

    eg: 01000010  means layers 2 (physical) and 7 (Application)
                  are served.

Note:  This string is 8 digits long.

See $info->has_layer()

(C<sysServices>)

=item $info->ports()

Number of interfaces available on this device.

Not too useful as the number of SNMP interfaces usually does not
correspond with the number of physical ports

(C<ifNumber>)

=item $info->ipforwarding()

The indication of whether the entity is acting as an IP gateway

Returns either forwarding or not-forwarding

(C<ipForwarding>)

=back

=head2 Table Methods

Each of these methods returns a hash_reference to a hash keyed on the
interface index in SNMP.

Example : $info->interfaces() might return

    { '1.12' => 'FastEthernet/0',
      '2.15' => 'FastEthernet/1',
      '9.99' => 'FastEthernet/2'
    }

The key is what you would see if you were to do an snmpwalk, and in some cases
changes between reboots of the network device.

=head2 Partial Table Fetches

If you want to get only a part of an SNMP table or a single instance from the
table and you know the IID for the part of the table that you want, you can
specify it in the call:

    $local_routes = $info->ipr_route('192.168.0');

This will only fetch entries in the table that start with C<192.168.0>, which
in this case are routes on the local network.

Remember that you must supply the partial IID (a numeric OID).

Partial table results are not cached.

=head2 Interface Information

=over

=item $info->interfaces()

This methods is overridden in each subclass to provide a
mapping between the Interface Table Index (iid) and the physical port name.

=item $info->if_ignore()

Returns a reference to a hash where key values that exist are
interfaces to ignore.

Ignored interfaces are ones that are usually not physical ports or Virtual
Lans (VLANs) such as the Loopback interface, or the CPU interface.

=cut

sub if_ignore {

    # 接口忽略方法 - 返回要忽略的接口哈希，默认为空
    # 这是一个可重写的方法，子类可以重写此方法来指定要忽略的接口
    # 返回的哈希键是接口索引，值为1表示忽略该接口

    my %nothing;
    return \%nothing;
}

=item $info->bulkwalk_no()

Returns 0.  Is an overridable method used for turn off bulkwalk for the
device class.

=cut

sub bulkwalk_no {

    # 批量遍历关闭方法 - 返回0，是可重写的方法，用于关闭设备类的批量遍历
    # 某些设备不支持SNMP批量操作，子类可以重写此方法返回1来禁用批量遍历
    return 0;
}

=item $info->i_index()

Default SNMP IID to Interface index.

(C<ifIndex>)

=item $info->i_description()

Description of the interface. Usually a little longer single word name that is
both human and machine friendly.  Not always.

(C<ifDescr>)

=item $info->i_type()

Interface type, such as Vlan, Ethernet, Serial

(C<ifType>)

=item $info->i_mtu()

INTEGER. Interface MTU value.

(C<ifMtu>)

=item $info->i_speed()

Speed of the link, human format.  See munge_speed() later in document for
details.

(C<ifSpeed>, C<ifHighSpeed> if necessary)

=cut

sub i_speed {

    # 接口速度方法 - 返回接口速度，处理高速接口的特殊情况
    # 对于高速接口（如千兆、万兆以太网），需要特殊处理
    my $info    = shift;
    my $partial = shift;    # 部分表获取参数 / Partial table fetch parameter

    # 获取原始接口速度数据
    my $i_speed = $info->orig_i_speed($partial);

    # 处理高速接口（4294967295表示需要查询高速速度）
    # 当ifSpeed返回4294967295时，表示接口速度超过32位整数范围
    my $i_speed_high = undef;
    foreach my $i ( keys %$i_speed ) {

        # 检查是否为高速接口标识符
        if ( $i_speed->{$i} eq "4294967295" ) {

            # 获取高速接口速度数据（仅在需要时）
            $i_speed_high = $info->i_speed_high($partial)
                unless defined($i_speed_high);

            # 用高速速度替换标识符
            $i_speed->{$i} = $i_speed_high->{$i} if ( $i_speed_high->{$i} );
        }
    }
    return $i_speed;
}

=item $info->i_speed_raw()

Speed of the link in bits per second without munging.
If i_speed_high is available it will be used and multiplied by 1_000_000.

(C<ifSpeed>, C<ifHighSpeed> if necessary)

=cut

sub i_speed_raw {

    # 原始接口速度方法 - 返回每秒比特数的链路速度，不进行格式化
    # 返回原始的速度值，不进行人类可读的格式化处理
    my $info    = shift;
    my $partial = shift;    # 部分表获取参数 / Partial table fetch parameter

    # 临时移除速度格式化以获取原始值
    # 保存当前的格式化设置，稍后恢复
    my $munge_i_speed = delete $info->{munge}{i_speed};

    # 也适用于高速接口，如TenGigabitEthernet
    my $munge_i_speed_high = delete $info->{munge}{i_speed_high};

    # 获取原始接口速度数据
    my $i_speed_raw = $info->orig_i_speed($partial);

    # 处理高速接口，将高速速度乘以1,000,000
    # 高速接口速度以兆比特为单位，需要转换为比特
    my $i_speed_high = undef;
    foreach my $i ( keys %$i_speed_raw ) {

        # 检查是否为高速接口标识符
        if ( $i_speed_raw->{$i} eq "4294967295" ) {

            # 获取高速接口速度数据（仅在需要时）
            $i_speed_high = $info->i_speed_high($partial)
                unless defined($i_speed_high);

            # 将高速速度转换为每秒比特数
            $i_speed_raw->{$i} = ( $i_speed_high->{$i} * 1_000_000 )
                if ( $i_speed_high->{$i} );
        }
    }

    # 恢复速度格式化设置
    $info->{munge}{i_speed}      = $munge_i_speed;
    $info->{munge}{i_speed_high} = $munge_i_speed_high;

    return $i_speed_raw;
}

=item $info->i_speed_high()

Speed of a high-speed link, human format.  See munge_highspeed() later in
document for details.  You should not need to call this directly, as
i_speed() will call it if it needs to.

(C<ifHighSpeed>)

=item $info->i_mac()

MAC address of the interface.  Note this is just the MAC of the port, not
anything connected to it.

(C<ifPhysAddress>)

=item $info->i_up()

Link Status of the interface.  Typical values are 'up' and 'down'.

(C<ifOperStatus>)

=item $info->i_up_admin()

Administrative status of the port.  Typical values are 'enabled' and 'disabled'.

(C<ifAdminStatus>)

=item $info->i_lastchange()

The value of C<sysUpTime> when this port last changed states (up,down).

(C<ifLastChange>)

=item $info->i_name()

Interface Name field.  Supported by a smaller subset of devices, this fields
is often human set.

(C<ifName>)

=item $info->i_alias()

Interface Name field.  For certain devices this is a more human friendly form
of i_description().  For others it is a human set field like i_name().

(C<ifAlias>)

=back

=head2 Interface Statistics

=over

=item $info->i_octet_in(), $info->i_octet_out(),
$info->i_octet_in64(), $info->i_octet_out64()

Bandwidth.

Number of octets sent/received on the interface including framing characters.

64 bit version may not exist on all devices.

NOTE: To manipulate 64 bit counters you need to use Math::BigInt, since the
values are too large for a normal Perl scalar.   Set the global
$SNMP::Info::BIGINT to 1 , or pass the BigInt value to new() if you want
SNMP::Info to do it for you.


(C<ifInOctets>) (C<ifOutOctets>)
(C<ifHCInOctets>) (C<ifHCOutOctets>)

=item $info->i_errors_in(), $info->i_errors_out()

Number of packets that contained an error preventing delivery.  See C<IF-MIB>
for more info.

(C<ifInErrors>) (C<ifOutErrors>)

=item $info->i_pkts_ucast_in(), $info->i_pkts_ucast_out(),
$info->i_pkts_ucast_in64(), $info->i_pkts_ucast_out64()

Number of packets not sent to a multicast or broadcast address.

64 bit version may not exist on all devices.

(C<ifInUcastPkts>) (C<ifOutUcastPkts>)
(C<ifHCInUcastPkts>) (C<ifHCOutUcastPkts>)

=item $info->i_pkts_nucast_in(), $info->i_pkts_nucast_out(),

Number of packets sent to a multicast or broadcast address.

These methods are deprecated by i_pkts_multi_in() and i_pkts_bcast_in()
according to C<IF-MIB>.  Actual device usage may vary.

(C<ifInNUcastPkts>) (C<ifOutNUcastPkts>)

=item $info->i_pkts_multi_in() $info->i_pkts_multi_out(),
$info->i_pkts_multi_in64(), $info->i_pkts_multi_out64()

Number of packets sent to a multicast address.

64 bit version may not exist on all devices.

(C<ifInMulticastPkts>) (C<ifOutMulticastPkts>)
(C<ifHCInMulticastPkts>) (C<ifHCOutMulticastPkts>)

=item $info->i_pkts_bcast_in() $info->i_pkts_bcast_out(),
$info->i_pkts_bcast_in64() $info->i_pkts_bcast_out64()

Number of packets sent to a broadcast address on an interface.

64 bit version may not exist on all devices.

(C<ifInBroadcastPkts>) (C<ifOutBroadcastPkts>)
(C<ifHCInBroadcastPkts>) (C<ifHCOutBroadcastPkts>)

=item $info->i_discards_in() $info->i_discards_out()

"The number of inbound packets which were chosen to be discarded even though
no errors had been detected to prevent their being deliverable to a
higher-layer protocol.  One possible reason for discarding such a packet could
be to free up buffer space."  (C<IF-MIB>)

(C<ifInDiscards>) (C<ifOutDiscards>)

=item $info->i_bad_proto_in()

"For packet-oriented interfaces, the number of packets received via the
interface which were discarded because of an unknown or unsupported protocol.
For character-oriented or fixed-length interfaces that support protocol
multiplexing the number of transmission units received via the interface which
were discarded because of an unknown or unsupported protocol.  For any
interface that does not support protocol multiplexing, this counter will always
be 0."

(C<ifInUnknownProtos>)

=item $info->i_qlen_out()

"The length of the output packet queue (in packets)."

(C<ifOutQLen>)

=item $info->i_specific()

See C<IF-MIB> for full description

(C<ifSpecific>)

=back

=head2 IPv4 Address Table

Each entry in this table is an IPv4 address in use on this device.  Usually
this is implemented in Layer3 Devices. These methods try the deprecated IPv4
address table C<IP-MIB::ipAddrTable> first due to its prevalence and will try
the current C<IP-MIB::ipAddressTable> if it doesn't return any results.
C<IP-MIB::ipAddressTable> results are filtered to only return IPv4 unicast
addresses and modified to match the return format of the older table for
backwards compatibility.

See documentation in L<SNMP::Info::IPv6> for IPv6 Address Table.

=over

=item $info->ip_index()

Maps the IPv4 addresses to the interface index

(C<ipAdEntIfIndex>) or filtered and index modified (C<ipAddressIfIndex>)

=item $info->ip_table()

Maps the Table to the IPv4 address

(C<ipAdEntAddr>) or address extracted from (C<ipAddressIfIndex>)

=item $info->ip_netmask()

Gives netmask setting for IPv4 table entry.

(C<ipAdEntNetMask>) or netmask calculated from (C<ipAddressPrefix>)

=item $info->ip_broadcast()

Gives the value of the least-significant bit in the IPv4 broadcast address
either 1 or 0.

(C<ipAdEntBcastAddr>), there is no equivalent from the
C<IP-MIB::ipAddressTable>

=back

=head2 IP Routing Table

=over

=item $info->ipr_route()

The route in question.  A value of 0.0.0.0 is the default gateway route.

(C<ipRouteDest>)

=item $info->ipr_if()

The interface (IID) that the route is on.  Use interfaces() to map.

(C<ipRouteIfIndex>)

=item $info->ipr_1()

Primary routing metric for this route.

(C<ipRouteMetric1>)

=item $info->ipr_2()

If metrics are not used, they should be set to -1

(C<ipRouteMetric2>)

=item $info->ipr_3()

(C<ipRouteMetric3>)

=item $info->ipr_4()

(C<ipRouteMetric4>)

=item $info->ipr_5()

(C<ipRouteMetric5>)

=item $info->ipr_dest()

From RFC1213:

  "The IP address of the next hop of this route.
  (In the case of a route bound to an interface
  which is realized via a broadcast media, the value
  of this field is the agent's IP address on that
  interface.)"

(C<ipRouteNextHop>)

=item $info->ipr_type()

From RFC1213:

    other(1),        -- none of the following
    invalid(2),      -- an invalidated route
                     -- route to directly
    direct(3),       -- connected (sub-)network
                     -- route to a non-local
    indirect(4)      -- host/network/sub-network


      "The type of route.  Note that the values
      direct(3) and indirect(4) refer to the notion of
      direct and indirect routing in the IP
      architecture.

      Setting this object to the value invalid(2) has
      the effect of invalidating the corresponding entry
      in the ipRouteTable object.  That is, it
      effectively disassociates the destination
      identified with said entry from the route
      identified with said entry.  It is an
      implementation-specific matter as to whether the
      agent removes an invalidated entry from the table.
      Accordingly, management stations must be prepared
      to receive tabular information from agents that
      corresponds to entries not currently in use.
      Proper interpretation of such entries requires
      examination of the relevant ipRouteType object."

(C<ipRouteType>)

=item $info->ipr_proto()

From RFC1213:

    other(1),       -- none of the following
                    -- non-protocol information,
                    -- e.g., manually configured
    local(2),       -- entries
                    -- set via a network
    netmgmt(3),     -- management protocol
                    -- obtained via ICMP,
    icmp(4),        -- e.g., Redirect
                    -- the remaining values are
                    -- all gateway routing
                    -- protocols
    egp(5),
    ggp(6),
    hello(7),
    rip(8),
    is-is(9),
    es-is(10),
    ciscoIgrp(11),
    bbnSpfIgp(12),
    ospf(13),
    bgp(14)

(C<ipRouteProto>)

=item $info->ipr_age()

Seconds since route was last updated or validated.

(C<ipRouteAge>)

=item $info->ipr_mask()

Subnet Mask of route. 0.0.0.0 for default gateway.

(C<ipRouteMask>)

=item $info->ipr_info()

Reference to MIB definition specific to routing protocol.

(C<ipRouteInfo>)

=back

=head2 Topology Information

Based upon the manufacturer and software version devices may support some
combination of Layer 2 topology protocol information.  SNMP::Info
supports querying Link Layer Discovery Protocol (LLDP), Cisco Discovery
Protocol (CDP), SynOptics/Bay/Nortel/Avaya Network Management Protocol
(SONMP), Foundry/Brocade Discovery Protocol (FDP), Extreme Discovery
Protocol (EDP), and Alcatel Mapping Adjacency Protocol (AMAP).

For protocol specific information and implementation:

=over

=item AMAP: See L<SNMP::Info::AMAP> for details.

=item CDP: See L<SNMP::Info::CDP> for details.

=item EDP: See L<SNMP::Info::EDP> for details.

=item FDP: See L<SNMP::Info::FDP> for details.

=item LLDP: See L<SNMP::Info::LLDP> for details.

=item SONMP: See L<SNMP::Info::SONMP> for details.

=back

=head3 Topology Capabilities

=over

=item $info->has_topo()

Reports Layer 2 topology protocols which are supported and running on
a device.

Returns either a reference to an array of protocols, possible values
being: C<lldp>, C<cdp>, C<sonmp>, C<fdp>, C<edp>, C<amap> or C<undef> if
no protocols are supported or running.

=back

=cut

sub ip_index {

    # IP索引方法 - 返回IP地址到接口索引的映射
    # 用于将IP地址映射到相应的网络接口
    my $self = shift;

    # 首先尝试获取旧的IP索引数据
    # 优先使用旧的IP索引格式（兼容性考虑）
    my $o_ip_idx = $self->old_ip_index();
    return $o_ip_idx
        if ( ref {} eq ref $o_ip_idx and scalar keys %$o_ip_idx );

    # 由于调用者可能使用旧的iid来获取IP，需要从索引中去除协议和长度信息
    # 获取新的IP索引和类型信息
    my $n_ip_idx  = $self->new_ip_index() || {};
    my $n_ip_type = $self->new_ip_type()  || {};

    my %ip_index;

    # 遍历新的IP索引，只处理单播IPv4地址
    # 过滤掉广播、组播等非单播地址
    foreach my $iid ( keys %$n_ip_idx ) {

        # 跳过非单播地址
        next unless $n_ip_type->{$iid} and $n_ip_type->{$iid} eq 'unicast';
        my @parts = split( /\./, $iid );
        my $type  = shift(@parts);
        my $len   = shift(@parts);

        # 只处理IPv4地址（类型1，长度4）
        # Only process IPv4 addresses (type 1, length 4)
        next unless ( ( $type == 1 ) and ( $len == 4 ) );

        # 重新组合索引，去除协议和长度信息
        my $new_iid = join( ".", @parts );
        $ip_index{$new_iid} = $n_ip_idx->{$iid};
    }
    return \%ip_index;
}

sub ip_table {

    # IP表方法 - 返回IP地址表，键和值都是IP地址
    my $self = shift;

    # 首先尝试获取旧的IP表数据
    my $o_ip_table = $self->old_ip_table();
    return $o_ip_table
        if ( ref {} eq ref $o_ip_table and scalar keys %$o_ip_table );

    # 获取新的IP索引和类型信息
    my $n_ip_idx  = $self->new_ip_index() || {};
    my $n_ip_type = $self->new_ip_type()  || {};

    my %ip_table;

    # 遍历新的IP索引，只处理单播IPv4地址
    foreach my $iid ( keys %$n_ip_idx ) {

        # 跳过非单播地址
        next unless $n_ip_type->{$iid} and $n_ip_type->{$iid} eq 'unicast';
        my @parts = split( /\./, $iid );
        my $type  = shift(@parts);
        my $len   = shift(@parts);

        # 只处理IPv4地址（类型1，长度4）
        # Only process IPv4 addresses (type 1, length 4)
        next unless ( ( $type == 1 ) and ( $len == 4 ) );

        # 重新组合索引，去除协议和长度信息
        my $new_iid = join( ".", @parts );

        # IP表使用相同的键和值
        # IP table uses same key and value
        $ip_table{$new_iid} = $new_iid;
    }
    return \%ip_table;
}

sub ip_netmask {

    # IP子网掩码方法 - 返回IP地址到子网掩码的映射
    # Returns a hash mapping IP addresses to subnet masks
    my $self = shift;

    # 首先尝试获取旧的IP子网掩码数据
    # First try to get old IP netmask data
    my $o_ip_mask = $self->old_ip_netmask();
    return $o_ip_mask
        if ( ref {} eq ref $o_ip_mask and scalar keys %$o_ip_mask );

    # 获取新的IP前缀和类型信息
    # Get new IP prefix and type information
    my $n_ip_pfx  = $self->new_ip_prefix() || {};
    my $n_ip_type = $self->new_ip_type()   || {};

    my %ip_netmask;

    # 遍历新的IP前缀，只处理单播IPv4地址
    # Iterate through new IP prefix, only process unicast IPv4 addresses
    foreach my $iid ( keys %$n_ip_pfx ) {

        # 跳过非单播地址
        next unless $n_ip_type->{$iid} and $n_ip_type->{$iid} eq 'unicast';
        my @parts = split( /\./, $iid );
        my $type  = shift(@parts);
        my $len   = shift(@parts);

        # 只处理IPv4地址（类型1，长度4）
        # Only process IPv4 addresses (type 1, length 4)
        next unless ( ( $type == 1 ) and ( $len == 4 ) );

        # 处理前缀信息
        # Process prefix information
        my $prefix = $n_ip_pfx->{$iid};

        # 跳过无效前缀
        # Skip invalid prefixes
        next if ( !$prefix || $prefix =~ /0\.0$/ );

        # 提取CIDR表示法中的前缀长度
        # Extract prefix length from CIDR notation
        if ( $prefix =~ /\.(\d+)$/ ) {
            $prefix = $1;
        }

        # 重新组合索引，去除协议和长度信息
        my $new_iid = join( ".", @parts );

        # 使用NetAddr::IP::Lite计算子网掩码
        # Use NetAddr::IP::Lite to calculate subnet mask
        my $mask = eval {
            NetAddr::IP::Lite->new( $new_iid . '/' . $prefix )->mask();
        }
            || undef;

        $ip_netmask{$new_iid} = $mask;
    }
    return \%ip_netmask;
}

sub has_topo {

    # 拓扑发现能力方法 - 检查设备支持的拓扑发现协议
    # 返回设备支持的网络拓扑发现协议列表
    my $self = shift;

    my @topo_cap;

    # 检查各种拓扑发现协议的支持情况
    # 通过调用相应的has*方法来检查协议支持

    # LLDP (Link Layer Discovery Protocol) - 链路层发现协议
    # 标准化的链路层发现协议，支持多厂商设备
    push( @topo_cap, 'lldp' )
        if ( $self->can('hasLLDP') && $self->hasLLDP() );

    # CDP (Cisco Discovery Protocol) - Cisco发现协议
    # Cisco专有的设备发现协议
    push( @topo_cap, 'cdp' ) if $self->can('hasCDP') && $self->hasCDP();

    # SONMP (SynOptics Network Management Protocol) - SynOptics网络管理协议
    # 用于SynOptics/Bay/Nortel/Avaya设备
    push( @topo_cap, 'sonmp' )
        if $self->can('hasSONMP') && $self->hasSONMP();

    # FDP (Foundry Discovery Protocol) - Foundry发现协议
    push( @topo_cap, 'fdp' ) if $self->can('hasFDP') && $self->hasFDP();

    # EDP (Extreme Discovery Protocol) - Extreme发现协议
    push( @topo_cap, 'edp' ) if $self->can('hasEDP') && $self->hasEDP();

    # AMAP (Alcatel Management Access Protocol) - 阿尔卡特管理访问协议
    push( @topo_cap, 'amap' ) if $self->can('hasAMAP') && $self->hasAMAP();

    # 返回支持的协议列表，如果没有则返回undef
    # Return list of supported protocols, or undef if none
    if (@topo_cap) {
        return \@topo_cap;
    }
    else {
        return;
    }
}

sub _get_topo_data {

# 内部拓扑数据获取方法 - 从多个拓扑协议收集数据
# Internal topology data retrieval method - collects data from multiple topology protocols
    my $self     = shift;
    my $partial  = shift;    # 部分表获取参数 / Partial table fetch parameter
    my $topo_cap = shift;    # 拓扑能力数组引用 / Topology capability array reference
    my $method   = shift || '';    # 方法名称 / Method name

    # 只处理有效的拓扑方法类型
    # Only process valid topology method types
    return unless $method =~ /(ip|if|port|id|platform|cap)/;

    my %t_data;

    # 遍历所有支持的拓扑协议
    # Iterate through all supported topology protocols
    foreach my $proto (@$topo_cap) {

        # 只处理已知的拓扑协议
        # Only process known topology protocols
        next unless $proto =~ /(lldp|cdp|sonmp|fdp|edp|amap)/;

        # 构建协议特定的方法名称
        # Build protocol-specific method name
        my $method_name = "$proto" . "_$method";

        # 调用协议特定的方法获取数据
        # Call protocol-specific method to get data
        my $cdp = $self->$method_name($partial) || {};

        # 处理返回的数据，过滤掉未定义的值
        # Process returned data, filter out undefined values
        foreach my $iid ( keys %$cdp ) {
            my $ip = $cdp->{$iid};
            next unless defined $ip;

            # 将数据添加到结果哈希中
            # Add data to result hash
            $t_data{$iid} = $ip;
        }
    }
    return \%t_data;
}

=head3 Common Topology Table Information

The common topology table methods below will query the
device for information from the specified topology protocols and return a
single hash combining all information. As a result, there may be identical
topology information returned from the two protocols causing duplicate
entries.  It is the calling program's responsibility to identify any
duplicate entries and remove duplicates if necessary.  If it is necessary
to understand which protocol provided the information, utilize the protocol
specific methods directly rather than the generic methods.

The methods support partial table fetches by providing a partial as the
first argument.

If a reference to an array is provided as the second argument, those
protocols will be queried for information.  The supported array values are:
C<lldp>, C<cdp>, C<sonmp>, C<fdp>, C<edp>, C<amap>.

If nothing is passed in as the second argument, the methods will call
has_topo() to determine supported and running topology protocols on the
device.

=over

=item $info->c_ip(partial, topology_protocol_arrayref)

Returns reference to hash.  Key: iid, Value: remote IPv4 address

If multiple entries exist with the same local port, c_if(), with the
same IPv4 address, c_ip(), it may be a duplicate entry.

If multiple entries exist with the same local port, c_if(), with different
IPv4 addresses, c_ip(), there is either a device in between two or
more devices utilizing a different topology protocol or multiple devices
which are not directly connected.

Use the protocol specific methods to dig deeper.

=cut

sub c_ip {

    # 邻居IP地址方法 - 返回邻居设备的IPv4地址
    # 通过拓扑发现协议获取邻居设备的IP地址信息
    my $self     = shift;
    my $partial  = shift;    # 部分表获取参数 / Partial table fetch parameter
    my $topo_cap = shift;    # 拓扑协议数组引用 / Topology protocol array reference

    # 如果没有提供拓扑能力，则使用默认行为
    # 自动检测设备支持的拓扑协议
    if ( !$topo_cap ) {

        # 检查设备支持的拓扑协议
        # 调用has_topo()方法获取支持的协议列表
        my $topo_test = $self->has_topo();
        if ($topo_test) {
            $topo_cap = $topo_test;
        }
        else {
            # 设备不支持任何拓扑协议
            # 无法获取邻居信息
            return;
        }
    }

    # 调用内部方法获取拓扑数据
    # Call internal method to get topology data
    return _get_topo_data( $self, $partial, $topo_cap, 'ip' );
}

=item $info->c_if(partial, topology_protocol_arrayref)

Returns reference to hash.  Key: iid, Value: local device port (interfaces)

=cut

sub c_if {

    # 邻居接口方法 - 返回本地设备端口（接口）信息
    # 通过拓扑发现协议获取本地接口与邻居设备的连接信息
    my $self     = shift;
    my $partial  = shift;    # 部分表获取参数 / Partial table fetch parameter
    my $topo_cap = shift;    # 拓扑协议数组引用 / Topology protocol array reference

    # 如果没有提供拓扑能力，则使用默认行为
    # 自动检测设备支持的拓扑协议
    if ( !$topo_cap ) {

        # 检查设备支持的拓扑协议
        # 调用has_topo()方法获取支持的协议列表
        my $topo_test = $self->has_topo();
        if ($topo_test) {
            $topo_cap = $topo_test;
        }
        else {
            # 设备不支持任何拓扑协议
            # 无法获取邻居接口信息
            return;
        }
    }

    # 调用内部方法获取拓扑数据
    # Call internal method to get topology data
    return _get_topo_data( $self, $partial, $topo_cap, 'if' );
}

=item $info->c_port(partial, topology_protocol_arrayref)

Returns reference to hash. Key: iid, Value: remote port (interfaces)

=cut

sub c_port {

    # 邻居端口方法 - 返回远程端口（接口）信息
    # 通过拓扑发现协议获取邻居设备的端口信息
    my $self     = shift;
    my $partial  = shift;    # 部分表获取参数 / Partial table fetch parameter
    my $topo_cap = shift;    # 拓扑协议数组引用 / Topology protocol array reference

    # 如果没有提供拓扑能力，则使用默认行为
    # 自动检测设备支持的拓扑协议
    if ( !$topo_cap ) {

        # 检查设备支持的拓扑协议
        # 调用has_topo()方法获取支持的协议列表
        my $topo_test = $self->has_topo();
        if ($topo_test) {
            $topo_cap = $topo_test;
        }
        else {
            # 设备不支持任何拓扑协议
            # 无法获取邻居端口信息
            return;
        }
    }

    # 调用内部方法获取拓扑数据
    # Call internal method to get topology data
    return _get_topo_data( $self, $partial, $topo_cap, 'port' );
}

=item $info->c_id(partial, topology_protocol_arrayref)

Returns reference to hash. Key: iid, Value: string value used to identify the
chassis component associated with the remote system.

Note: SONMP does not return this information.

=cut

sub c_id {

    # 邻居ID方法 - 返回用于识别远程系统机箱组件的字符串值
    # 通过拓扑发现协议获取邻居设备的唯一标识符
    my $self     = shift;
    my $partial  = shift;    # 部分表获取参数 / Partial table fetch parameter
    my $topo_cap = shift;    # 拓扑协议数组引用 / Topology protocol array reference

    # 如果没有提供拓扑能力，则使用默认行为
    # 自动检测设备支持的拓扑协议
    if ( !$topo_cap ) {

        # 检查设备支持的拓扑协议
        # 调用has_topo()方法获取支持的协议列表
        my $topo_test = $self->has_topo();
        if ($topo_test) {
            $topo_cap = $topo_test;
        }
        else {
            # 设备不支持任何拓扑协议
            # 无法获取邻居ID信息
            return;
        }
    }

    # 注意：SONMP不返回此信息
    # Note: SONMP does not return this information
    # 调用内部方法获取拓扑数据
    # Call internal method to get topology data
    return _get_topo_data( $self, $partial, $topo_cap, 'id' );
}

=item $info->c_platform(partial, topology_protocol_arrayref)

Returns reference to hash.  Key: iid, Value: Remote Device Type

Note:  EDP does not provide this information.  LLDP uses (C<lldpRemSysDesc>)
or C<lldp_rem_sysname> as the closest match.

=cut

sub c_platform {

    # 邻居平台方法 - 返回远程设备类型信息
    # 通过拓扑发现协议获取邻居设备的平台类型信息
    my $self     = shift;
    my $partial  = shift;    # 部分表获取参数 / Partial table fetch parameter
    my $topo_cap = shift;    # 拓扑协议数组引用 / Topology protocol array reference

    # 如果没有提供拓扑能力，则使用默认行为
    # 自动检测设备支持的拓扑协议
    if ( !$topo_cap ) {

        # 检查设备支持的拓扑协议
        # 调用has_topo()方法获取支持的协议列表
        my $topo_test = $self->has_topo();
        if ($topo_test) {
            $topo_cap = $topo_test;
        }
        else {
            # 设备不支持任何拓扑协议
            # 无法获取邻居平台信息
            return;
        }
    }

# 注意：EDP不提供此信息。LLDP使用lldpRemSysDesc或lldp_rem_sysname作为最接近的匹配
# Note: EDP does not provide this information. LLDP uses lldpRemSysDesc or lldp_rem_sysname as the closest match
# 调用内部方法获取拓扑数据
# Call internal method to get topology data
    return _get_topo_data( $self, $partial, $topo_cap, 'platform' );
}

=item $info->c_cap(partial, topology_protocol_arrayref)

Returns reference to hash of arrays.  Key: iid, Value: Array of capabilities
supported by the device.  See the specific protocol class for string values
which could be elements within the array.

Note:  Only CDP and LLDP support this method.

=cut

sub c_cap {

    # 邻居能力方法 - 返回设备支持的能力数组的哈希引用
    # 通过拓扑发现协议获取邻居设备的功能能力信息
    my $self     = shift;
    my $partial  = shift;    # 部分表获取参数 / Partial table fetch parameter
    my $topo_cap = shift;    # 拓扑协议数组引用 / Topology protocol array reference

    # 如果没有提供拓扑能力，则使用默认行为
    # 自动检测设备支持的拓扑协议
    if ( !$topo_cap ) {

        # 检查设备支持的拓扑协议
        # 调用has_topo()方法获取支持的协议列表
        my $topo_test = $self->has_topo();
        if ($topo_test) {
            $topo_cap = $topo_test;
        }
        else {
            # 设备不支持任何拓扑协议
            # 无法获取邻居能力信息
            return;
        }
    }

    # 注意：只有CDP和LLDP支持此方法
    # Note: Only CDP and LLDP support this method
    # 调用内部方法获取拓扑数据
    # Call internal method to get topology data
    return _get_topo_data( $self, $partial, $topo_cap, 'cap' );
}

=back

=head1 SETTING DATA VIA SNMP

This section explains how to use SNMP::Info to do SNMP Set operations.

=over

=item $info->set_METHOD($value)

Sets the global METHOD to value.  Assumes that iid is .0

Returns if failed, or the return value from SNMP::Session::set() (snmp_errno)

 $info->set_location("Here!");

=item $info->set_METHOD($value,$iid)

Table Methods. Set iid of method to value.

Returns if failed, or the return value from SNMP::Session::set() (snmp_errno)

 # Disable a port administratively
 my %if_map = reverse %{$info->interfaces()}
 $info->set_i_up_admin('down', $if_map{'FastEthernet0/0'})
    or die "Couldn't disable the port. ",$info->error(1);

=back

NOTE: You must be connected to your device with a C<ReadWrite> community
string in order for set operations to work.

NOTE: This will only set data listed in %FUNCS and %GLOBALS.  For data
acquired from overridden methods (subroutines) specific set_METHOD()
subroutines will need to be added if they haven't been already.

=head1 Quiet Mode

SNMP::Info will not chirp anything to STDOUT unless there is a serious error
(in which case it will probably die).

To get lots of debug info, set the Debug flag when calling new() or
call $info->debug(1);

When calling a method check the return value.  If the return value is undef
then check $info->error()

Beware, calling $info->error() clears the error.

 my $name = $info->name() or die "Couldn't get sysName!" . $name->error();

=head1 EXTENDING SNMP::INFO

To support a new class (vendor or platform) of device, add a Perl package with
the data structures and methods listed below.

If this seems a little scary, then the SNMP::Info developers are usually happy
to accept the SNMP data from your device and make an attempt at the class
themselves. Usually a "beta" release will go to CPAN for you to verify the
implementation.

=head2 Gathering MIB data for SNMP::Info Developers

The preference is to open a pull request in the github project. This
allows all developers to have visibility into the request.  Please include
pointers to the applicable platform MIBs.  For development we will need an
C<snmpwalk> of the device.  There is a tool now included in the SNMP::Info
distribution to help with this task, although you'll most likely need to
download the distribution from CPAN as it's included in the "C<contrib/util>"
directory.

The utility is named C<make_snmpdata.pl>. Run it with a command line like:

 ./make_snmpdata.pl -c community -i -d device_ip \
  -m /home/netdisco-mibs/rfc:/home/netdisco-mibs/net-snmp:/home/netdisco-mibs/dir3 \
  SNMPv2-MIB IF-MIB EtherLike-MIB BRIDGE-MIB Q-BRIDGE-MIB ENTITY-MIB \
  POWER-ETHERNET-MIB IPV6-MIB LLDP-MIB DEVICE-SPECIFIC-MIB-NAME(s) > output.txt

This will print to the file every MIB entry with data in a format that the
developers can use to emulate read operations without needing access to the
device.  Preference would be to mask any sensitive data in the output, zip
the file, and attach it to the github pull request. However, if you do not
feel comfortable uploading the output to the tracker you could e-mail it
to the developer that has claimed the ticket.

=head2 Data Structures required in new Subclass

A class inheriting this class must implement these data structures :

=over

=item $INIT

Used to flag if the MIBs have been loaded yet.

=cut

$INIT = 0;

=item %GLOBALS

Contains a hash in the form ( method_name => SNMP MIB leaf name )
These are scalar values such as name, uptime, etc.

To resolve MIB leaf name conflicts between private MIBs, you may prefix the
leaf name with the MIB replacing each - (dash) and : (colon) with
an _ (underscore).  For example, ALTEON_TIGON_SWITCH_MIB__agSoftwareVersion
would be used as the hash value instead of the net-snmp notation
ALTEON-TIGON-SWITCH-MIB::agSoftwareVersion.

When choosing the name for the methods, be aware that other new
Sub Modules might inherit this one to get it's features.  Try to
choose a prefix for methods that will give it's own name space inside
the SNMP::Info methods.

=cut

%GLOBALS = (

    # 全局变量哈希 - 定义标量SNMP对象到方法名的映射
    # 这些是单个值的SNMP对象，不是表条目

    # 来自SNMPv2-MIB的标准系统信息
    'id'          => 'sysObjectID',    # 系统对象标识符 - 设备的唯一标识
    'description' => 'sysDescr',       # 系统描述 - 设备的文本描述
    'uptime'      => 'sysUpTime',      # 系统运行时间 - 设备启动后的时间
    'contact'     => 'sysContact',     # 系统联系人 - 设备管理员信息
    'name'        => 'sysName',        # 系统名称 - 设备的主机名
    'location'    => 'sysLocation',    # 系统位置 - 设备的物理位置
    'layers'      => 'sysServices',    # 系统服务 - 设备支持的OSI层

    # 来自IF-MIB的接口信息
    'ports' => 'ifNumber',             # 接口数量 - 设备上的接口总数

    # 来自IP-MIB的IP转发信息
    'ipforwarding' => 'ipForwarding',    # IP转发状态 - 设备是否作为IP网关
);

=item %FUNCS

Contains a hash in the form ( method_name => SNMP MIB leaf name)
These are table entries, such as the C<ifIndex>

To resolve MIB leaf name conflicts between private MIBs, you may prefix the
leaf name with the MIB replacing each - (dash) and : (colon) with
an _ (underscore).  For example, ALTEON_TS_PHYSICAL_MIB__agPortCurCfgPortName
would be used as the hash value instead of the net-snmp notation
ALTEON-TS-PHYSICAL-MIB::agPortCurCfgPortName.

=cut

%FUNCS = (

    # 函数映射哈希 - 定义表方法名到SNMP MIB叶子节点的映射
    # 这些是表条目，如ifIndex等

    # IF-MIB::IfEntry - 接口表条目
    'interfaces' => 'ifIndex',    # 接口索引表

    # IF-MIB::IfXEntry - 扩展接口表条目
    'i_name' => 'ifName',         # 接口名称

    # IF-MIB::IfEntry - 标准接口表条目
    'i_index'           => 'ifIndex',              # 接口索引
    'i_description'     => 'ifDescr',              # 接口描述
    'i_type'            => 'ifType',               # 接口类型
    'i_mtu'             => 'ifMtu',                # 接口MTU
    'i_speed'           => 'ifSpeed',              # 接口速度
    'i_mac'             => 'ifPhysAddress',        # 接口物理地址(MAC)
    'i_up_admin'        => 'ifAdminStatus',        # 接口管理状态
    'i_up'              => 'ifOperStatus',         # 接口操作状态
    'i_lastchange'      => 'ifLastChange',         # 接口最后变化时间
    'i_octet_in'        => 'ifInOctets',           # 接收字节数
    'i_pkts_ucast_in'   => 'ifInUcastPkts',        # 接收单播包数
    'i_pkts_nucast_in'  => 'ifInNUcastPkts',       # 接收非单播包数
    'i_discards_in'     => 'ifInDiscards',         # 接收丢弃包数
    'i_errors_in'       => 'ifInErrors',           # 接收错误包数
    'i_bad_proto_in'    => 'ifInUnknownProtos',    # 接收未知协议包数
    'i_octet_out'       => 'ifOutOctets',          # 发送字节数
    'i_pkts_ucast_out'  => 'ifOutUcastPkts',       # 发送单播包数
    'i_pkts_nucast_out' => 'ifOutNUcastPkts',      # 发送非单播包数
    'i_discards_out'    => 'ifOutDiscards',        # 发送丢弃包数
    'i_errors_out'      => 'ifOutErrors',          # 发送错误包数
    'i_qlen_out'        => 'ifOutQLen',            # 输出队列长度
    'i_specific'        => 'ifSpecific',           # 接口特定信息

    # IF-MIB::IfStackTable - 接口堆栈表
    'i_stack_status' => 'ifStackStatus',           # 接口堆栈状态

    # IP-MIB::ipAddrTable - 已弃用的IPv4地址表
    'old_ip_index'   => 'ipAdEntIfIndex',          # 旧IP地址接口索引
    'old_ip_table'   => 'ipAdEntAddr',             # 旧IP地址表
    'old_ip_netmask' => 'ipAdEntNetMask',          # 旧IP地址子网掩码
    'ip_broadcast'   => 'ipAdEntBcastAddr',        # IP广播地址

    # IP-MIB::ipAddressTable - 新IP地址表
    'new_ip_index'  => 'ipAddressIfIndex',         # 新IP地址接口索引
    'new_ip_prefix' => 'ipAddressPrefix',          # 新IP地址前缀
    'new_ip_type'   => 'ipAddressType',            # 新IP地址类型

    # IF-MIB::ifXTable - 扩展接口表
    'i_speed_high'       => 'ifHighSpeed',             # 高速接口速度
    'i_pkts_multi_in'    => 'ifInMulticastPkts',       # 接收组播包数
    'i_pkts_multi_out'   => 'ifOutMulticastPkts',      # 发送组播包数
    'i_pkts_bcast_in'    => 'ifInBroadcastPkts',       # 接收广播包数
    'i_pkts_bcast_out'   => 'ifOutBroadcastPkts',      # 发送广播包数
    'i_octet_in64'       => 'ifHCInOctets',            # 64位接收字节数
    'i_octet_out64'      => 'ifHCOutOctets',           # 64位发送字节数
    'i_pkts_ucast_in64'  => 'ifHCInUcastPkts',         # 64位接收单播包数
    'i_pkts_ucast_out64' => 'ifHCOutUcastPkts',        # 64位发送单播包数
    'i_pkts_multi_in64'  => 'ifHCInMulticastPkts',     # 64位接收组播包数
    'i_pkts_multi_out64' => 'ifHCOutMulticastPkts',    # 64位发送组播包数
    'i_pkts_bcast_in64'  => 'ifHCInBroadcastPkts',     # 64位接收广播包数
    'i_pkts_bcast_out64' => 'ifHCOutBroadcastPkts',    # 64位发送广播包数
    'i_alias'            => 'ifAlias',                 # 接口别名

    # RFC-1213::ipRoute - 已弃用的IP路由表
    'ipr_route' => 'ipRouteDest',                      # 路由目标地址
    'ipr_if'    => 'ipRouteIfIndex',                   # 路由接口索引
    'ipr_1'     => 'ipRouteMetric1',                   # 路由度量1
    'ipr_2'     => 'ipRouteMetric2',                   # 路由度量2
    'ipr_3'     => 'ipRouteMetric3',                   # 路由度量3
    'ipr_4'     => 'ipRouteMetric4',                   # 路由度量4
    'ipr_5'     => 'ipRouteMetric5',                   # 路由度量5
    'ipr_dest'  => 'ipRouteNextHop',                   # 路由下一跳
    'ipr_type'  => 'ipRouteType',                      # 路由类型
    'ipr_proto' => 'ipRouteProto',                     # 路由协议
    'ipr_age'   => 'ipRouteAge',                       # 路由年龄
    'ipr_mask'  => 'ipRouteMask',                      # 路由掩码
    'ipr_info'  => 'ipRouteInfo',                      # 路由信息
);

=item %MIBS

A list of each mib needed.

    ('MIB-NAME' => 'itemToTestForPresence')

The value for each entry should be a MIB object to check for to make sure
that the MIB is present and has loaded correctly.

$info->init() will throw an exception if a MIB does not load.

=cut

%MIBS = (

    # MIB列表 - 定义所需的MIB文件及其测试对象
    # 用于确保MIB文件已正确加载

    # 包含这些MIB文件，以防本地Net-SNMP库编译时覆盖了默认MIB列表
    # 这些覆盖了本文件中定义的全局变量和函数
    'SNMPv2-MIB' => 'sysObjectID',    # SNMPv2标准MIB - 系统对象标识符

    # (#325) 'RFC1213-MIB' => 'ipRouteIfIndex',  # 已注释的RFC1213 MIB
    'IP-MIB' => 'ipAdEntAddr',        # IP管理信息库 - IP地址条目地址
    'IF-MIB' => 'ifIndex',            # 接口管理信息库 - 接口索引
);

=item %MUNGE

A map between method calls (from %FUNCS or %GLOBALS) and subroutine methods.
The subroutine called will be passed the data as it gets it from SNMP and
it should return that same data in a more human friendly format.

Sample %MUNGE:

 (my_ip     => \&munge_ip,
  my_mac    => \&munge_mac,
  my_layers => \&munge_dec2bin
 )

=cut

%MUNGE = (

    # 数据格式化映射 - 定义方法调用到格式化子程序的映射
    # 用于将SNMP原始数据转换为更人类友好的格式

    'ip'                 => \&munge_ip,           # IP地址格式化
    'mac'                => \&munge_mac,          # MAC地址格式化
    'i_mac'              => \&munge_mac,          # 接口MAC地址格式化
    'layers'             => \&munge_dec2bin,      # 层级信息十进制转二进制
    'i_speed'            => \&munge_speed,        # 接口速度格式化
    'i_speed_high'       => \&munge_highspeed,    # 高速接口速度格式化
    'i_octet_in64'       => \&munge_counter64,    # 64位接收字节计数器格式化
    'i_octet_out64'      => \&munge_counter64,    # 64位发送字节计数器格式化
    'i_pkts_ucast_in64'  => \&munge_counter64,    # 64位接收单播包计数器格式化
    'i_pkts_ucast_out64' => \&munge_counter64,    # 64位发送单播包计数器格式化
    'i_pkts_mutli_in64'  => \&munge_counter64,    # 64位接收组播包计数器格式化（拼写错误）
    'i_pkts_multi_out64' => \&munge_counter64,    # 64位发送组播包计数器格式化
    'i_pkts_bcast_in64'  => \&munge_counter64,    # 64位接收广播包计数器格式化
    'i_pkts_bcast_out64' => \&munge_counter64,    # 64位发送广播包计数器格式化
    'i_up'               => \&munge_i_up,         # 接口状态格式化
);

=back

=head2 Sample Subclass

Let's make a sample Layer 2 Device subclass.  This class
will inherit the Cisco Vlan module as an example.

----------------------- snip --------------------------------

 # SNMP::Info::Layer2::Sample

 package SNMP::Info::Layer2::Sample;

 $VERSION = 0.1;

 use strict;
 use warnings;

 use Exporter;
 use SNMP::Info::Layer2;
 use SNMP::Info::CiscoVTP;

 @SNMP::Info::Layer2::Sample::ISA = qw/SNMP::Info::Layer2
                                       SNMP::Info::CiscoVTP Exporter/;
 @SNMP::Info::Layer2::Sample::EXPORT_OK = qw//;

 our ($VERSION, %FUNCS, %GLOBALS, %MIBS, %MUNGE, $AUTOLOAD, $INIT, $DEBUG);

 %MIBS    = (%SNMP::Info::Layer2::MIBS,
             %SNMP::Info::CiscoVTP::MIBS,
             'SUPER-DOOPER-MIB'  => 'supermibobject',
            );

 %GLOBALS = (%SNMP::Info::Layer2::GLOBALS,
             %SNMP::Info::CiscoVTP::GLOBALS,
             'name'              => 'supermib_supername',
             'favorite_color'    => 'supermib_fav_color_object',
             'favorite_movie'    => 'supermib_fav_movie_val',
             );

 %FUNCS   = (%SNMP::Info::Layer2::FUNCS,
             %SNMP::Info::CiscoVTP::FUNCS,
             # Super Dooper MIB - Super Hero Table
             'super_hero_index'  => 'SuperHeroIfIndex',
             'super_hero_name'   => 'SuperHeroIfName',
             'super_hero_powers' => 'SuperHeroIfPowers',
            );


 %MUNGE   = (%SNMP::Info::Layer2::MUNGE,
             %SNMP::Info::CiscoVTP::MUNGE,
             'super_hero_powers' => \&munge_powers,
            );

 # Override uptime() method from %SNMP::Info::GLOBALS
 sub uptime {
     my $sample = shift;

     my $name   = $sample->name();

     # this is silly but you get the idea
     return '600' if defined $name ;
 }

 # Create our own munge function
 sub munge_powers {
     my $power = shift;

     # Take the returned obscure value and return something useful.
     return 'Fire' if $power =~ /reallyhot/i;
     return 'Ice'  if $power =~ /reallycold/i;

     # Else
     return $power;
 }

 # Copious Documentation here!!!
 =head1 NAME
 =head1 AUTHOR
 =head1 SYNOPSIS
 =head1 DESCRIPTION
 =head2 Inherited Classes
 =head2 Required MIBs
 =head1 GLOBALS
 =head2 Overrides
 =head1 TABLE METHODS
 =head2 Overrides
 =cut

 1; # don't forget this line
----------------------- snip --------------------------------


=head1 SNMP::INFO INTERNALS

=head2 Object Namespace

Internal data is stored with bareword keys. For example $info->{debug}

SNMP Data is stored or marked cached with keys starting with an underscore.
For example $info->{_name} is the cache for $info->name().

Cached Table data is stored in $info->store() and marked cached per above.

=head2 Package Globals

These set the default value for an object upon creation.

=over

=item $DEBUG

Default 0.  Sends copious debug info to stdout.  This global sets the object's
debug status in new() unless 'Debug' argument passed in new().  Change
objects' debug status with $info->debug().

=cut

$DEBUG = 0;

=item $BIGINT

Default 0.   Set to true to have 64 bit counters return Math::BigInt objects
instead of scalar string values.  See note under Interface Statistics about
64 bit values.

=cut

$BIGINT = 0;

=item $NOSUCH

Default 1.  Set to false to disable RetryNoSuch option for SNMP::Session.  Or
see method in new() to do it on an object scope.

=cut

$NOSUCH = 1;

=item $REPEATERS

Default 20.  MaxRepeaters for BULKWALK operations.  See C<perldoc SNMP> for
more info.  Can change by passing L</BulkRepeaters> option in new()

=cut

$REPEATERS = 20;

=back

=head2 Data Munging Callback Subroutines

=over

=item munge_speed()

Makes human friendly speed ratings using C<%SPEED_MAP>.

 %SPEED_MAP = (
                '56000'      => '56 kbps',
                '64000'      => '64 kbps',
                '115000'     => '115 kbps',
                '1500000'    => '1.5 Mbps',
                '1536000'    => 'T1',
                '1544000'    => 'T1',
                '2000000'    => '2.0 Mbps',
                '2048000'    => '2.048 Mbps',
                '3072000'    => 'Dual T1',
                '3088000'    => 'Dual T1',
                '4000000'    => '4.0 Mbps',
                '10000000'   => '10 Mbps',
                '11000000'   => '11 Mbps',
                '16000000'   => '16 Mbps',
                '16777216'   => '16 Mbps',
                '20000000'   => '20 Mbps',
                '44210000'   => 'T3',
                '44736000'   => 'T3',
                '45000000'   => '45 Mbps',
                '45045000'   => 'DS3',
                '46359642'   => 'DS3',
                '51850000'   => 'OC-1',
                '54000000'   => '54 Mbps',
                '64000000'   => '64 Mbps',
                '100000000'  => '100 Mbps',
                '149760000'  => 'ATM on OC-3',
                '155000000'  => 'OC-3',
                '155519000'  => 'OC-3',
                '155520000'  => 'OC-3',
                '200000000'  => '200 Mbps',
                '400000000'  => '400 Mbps',
                '599040000'  => 'ATM on OC-12',
                '622000000'  => 'OC-12',
                '622080000'  => 'OC-12',
                '1000000000' => '1.0 Gbps',
                '2000000000' => '2.0 Gbps',
                '2488000000' => 'OC-48',
                '2500000000' => '2.5 Gbps',
             )

Note: high speed interfaces (usually 1 Gbps or faster) have their link
speed in C<ifHighSpeed>. i_speed() automatically determines whether to use
C<ifSpeed> or C<ifHighSpeed>; if the latter is used, the value is munged by
munge_highspeed(). SNMP::Info can return speeds up to terabit levels this way.

=cut

%SPEED_MAP = (
    '56000'      => '56 kbps',
    '64000'      => '64 kbps',
    '115000'     => '115 kbps',
    '1500000'    => '1.5 Mbps',
    '1536000'    => 'T1',
    '1544000'    => 'T1',
    '2000000'    => '2.0 Mbps',
    '2048000'    => '2.048 Mbps',
    '3072000'    => 'Dual T1',
    '3088000'    => 'Dual T1',
    '4000000'    => '4.0 Mbps',
    '10000000'   => '10 Mbps',
    '11000000'   => '11 Mbps',
    '16000000'   => '16 Mbps',
    '16777216'   => '16 Mbps',
    '20000000'   => '20 Mbps',
    '44210000'   => 'T3',
    '44736000'   => 'T3',
    '45000000'   => '45 Mbps',
    '45045000'   => 'DS3',
    '46359642'   => 'DS3',
    '51850000'   => 'OC-1',
    '54000000'   => '54 Mbps',
    '64000000'   => '64 Mbps',
    '100000000'  => '100 Mbps',
    '149760000'  => 'ATM on OC-3',
    '155000000'  => 'OC-3',
    '155519000'  => 'OC-3',
    '155520000'  => 'OC-3',
    '200000000'  => '200 Mbps',
    '400000000'  => '400 Mbps',
    '599040000'  => 'ATM on OC-12',
    '622000000'  => 'OC-12',
    '622080000'  => 'OC-12',
    '1000000000' => '1.0 Gbps',
    '2000000000' => '2.0 Gbps',
    '2488000000' => 'OC-48',
    '2500000000' => '2.5 Gbps',
);

sub munge_speed {

    # 速度格式化方法 - 将速度值映射为人类友好的格式
    # 将SNMP接口速度值转换为可读的速度描述
    my $speed = shift;
    my $map   = $SPEED_MAP{$speed};

    # 调试输出（已注释）
    #print "  $speed -> $map  " if (defined $map);

    # 如果找到映射值则返回映射值，否则返回原始值
    return $map || $speed;
}

=item munge_highspeed()

Makes human friendly speed ratings for C<ifHighSpeed>.

=cut

sub munge_highspeed {

    # 高速速度格式化方法 - 为ifHighSpeed创建人类友好的速度评级
    # 将高速接口速度值转换为可读的速度描述
    my $speed = shift;
    my $fmt   = "%d Mbps";

    # 根据速度大小选择适当的单位
    # ifHighSpeed以1000000 bps为单位，需要转换为更友好的格式
    if ( $speed > 9999999 ) {
        $fmt = "%d Tbps";     # 超过10Gbps显示为Tbps
        $speed /= 1000000;    # 转换为Tbps单位
    }
    elsif ( $speed > 999999 ) {
        $fmt = "%.1f Tbps";     # 超过1Gbps显示为Tbps（带小数）
        $speed /= 1000000.0;    # 转换为Tbps单位
    }
    elsif ( $speed > 9999 ) {
        $fmt = "%d Gbps";
        $speed /= 1000;
    }
    elsif ( $speed > 999 ) {
        $fmt = "%.1f Gbps";
        $speed /= 1000.0;
    }

    # 返回格式化的速度字符串
    return sprintf( $fmt, $speed );
}

=item munge_ip()

Takes a binary IP and makes it dotted ASCII.

=cut

sub munge_ip {

    # IP地址格式化方法 - 将二进制IP转换为点分十进制ASCII格式
    my $ip = shift;
    return join( '.', unpack( 'C4', $ip ) );
}

=item munge_inetaddress()

Takes a binary IP address as defined by the SNMP InetAddress type and returns
it as human readable string.

=cut

sub munge_inetaddress {

    # 网络地址格式化方法 - 将SNMP InetAddress类型的二进制IP地址转换为人类可读字符串
    my $ip = shift;

    # 4字节 = IPv4
    if ( length($ip) == 4 ) {
        return SNMP::Info::munge_ip($ip);
    }

    # 16字节 = IPv6
    elsif ( length($ip) == 16 ) {
        return sprintf( "%x:%x:%x:%x:%x:%x:%x:%x", unpack( 'n8', $ip ) );
    }
    return '';
}

=item munge_mac()

Takes an octet stream (HEX-STRING) and returns a colon separated ASCII hex
string.

=cut

sub munge_mac {

    # MAC地址格式化方法 - 将八位字节流转换为冒号分隔的ASCII十六进制字符串
    my $mac = shift;
    return unless defined $mac;
    return unless length $mac;

    # 将MAC地址格式化为冒号分隔的十六进制格式
    $mac = join( ':', map { sprintf "%02x", $_ } unpack( 'C*', $mac ) );

    # 验证MAC地址格式是否正确
    return $mac if $mac =~ /^([0-9A-F][0-9A-F]:){5}[0-9A-F][0-9A-F]$/i;
    return;
}

=item munge_prio_mac()

Takes an 8-byte octet stream (HEX-STRING) and returns a colon separated ASCII
hex string.

=cut

sub munge_prio_mac {

    # 优先级MAC地址格式化方法 - 将8字节八位字节流转换为冒号分隔的ASCII十六进制字符串
    my $mac = shift;
    return unless defined $mac;
    return unless length $mac;

    # 将8字节MAC地址格式化为冒号分隔的十六进制格式
    $mac = join( ':', map { sprintf "%02x", $_ } unpack( 'C*', $mac ) );

    # 验证8字节MAC地址格式是否正确
    return $mac if $mac =~ /^([0-9A-F][0-9A-F]:){7}[0-9A-F][0-9A-F]$/i;
    return;
}

=item munge_prio_port()

Takes an 2-byte octet stream (HEX-STRING) and returns a colon separated ASCII
hex string.

=cut

sub munge_prio_port {

    # 优先级端口格式化方法 - 将2字节八位字节流转换为冒号分隔的ASCII十六进制字符串
    my $priop = shift;
    return unless defined $priop;
    return unless length $priop;

    # 将2字节端口格式化为冒号分隔的十六进制格式
    $priop = join( ':', map { sprintf "%02x", $_ } unpack( 'C*', $priop ) );

    # 验证2字节端口格式是否正确
    return $priop if $priop =~ /^([0-9A-F][0-9A-F]:){1}[0-9A-F][0-9A-F]$/i;
    return;
}

=item munge_octet2hex()

Takes a binary octet stream and returns an ASCII hex string.

=cut

sub munge_octet2hex {

    # 八位字节转十六进制方法 - 将二进制八位字节流转换为ASCII十六进制字符串
    my $oct = shift;
    return join( '', map { sprintf "%x", $_ } unpack( 'C*', $oct ) );
}

=item munge_dec2bin()

Takes a binary char and returns its ASCII binary representation.

=cut

sub munge_dec2bin {

    # 十进制转二进制方法 - 将二进制字符转换为其ASCII二进制表示
    my $num = shift;
    return unless defined $num;

    #return unless length($num);
    # 将数字转换为32位二进制字符串
    $num = unpack( "B32", pack( "N", $num ) );

    # 只返回最后8个字符
    $num =~ s/.*(.{8})$/$1/;
    return $num;
}

=item munge_bits()

Takes a SNMP2 'BITS' field and returns the ASCII bit string.

=cut

sub munge_bits {

    # 位字段格式化方法 - 将SNMP2 'BITS'字段转换为ASCII位字符串
    my $bits = shift;
    return unless defined $bits;

    return unpack( "B*", $bits );
}

=item munge_counter64()

If $BIGINT is set to true, then a Math::BigInt object is returned.
See Math::BigInt for details.

=cut

sub munge_counter64 {

    # 64位计数器格式化方法 - 如果$BIGINT设置为true，则返回Math::BigInt对象
    my $counter = shift;
    return          unless defined $counter;
    return $counter unless $BIGINT;

    # 创建大整数对象
    my $bigint = Math::BigInt->new($counter);
    return $bigint;
}

=item munge_i_up()

Net-SNMP tends to load C<RFC1213-MIB> first, and so ignores the
updated enumeration for C<ifOperStatus> in C<IF-MIB>.  This munge
handles the "newer" definitions for the enumeration in IF-MIB.

TODO: Get the precedence of MIBs and overriding of MIB data in Net-SNMP
figured out.  Hierarchy/precedence of MIBS in SNMP::Info.

=cut

sub munge_i_up {

    # 接口状态格式化方法 - 处理IF-MIB中ifOperStatus的更新枚举定义
    my $i_up = shift;
    return unless defined $i_up;

    # 接口操作状态映射表
    my %ifOperStatusMap = (
        '4' => 'unknown',
        '5' => 'dormant',
        '6' => 'notPresent',
        '7' => 'lowerLayerDown'
    );
    return $ifOperStatusMap{$i_up} || $i_up;
}

=item munge_port_list()

Takes an octet string representing a set of ports and returns a reference
to an array of binary values each array element representing a port.

If the element has a value of '1', then that port is included in the set of
ports; the port is not included if it has a value of '0'.

=cut

sub munge_port_list {

    # 端口列表格式化方法 - 将表示端口集合的八位字节字符串转换为二进制值数组引用
    my $oct = shift;
    return unless defined $oct;

    # 将八位字节字符串转换为二进制位数组
    my $list = [ split( //, unpack( "B*", $oct ) ) ];

    return $list;
}

=item munge_null()

Removes control characters from a string.

=cut

# munge_null() - 移除空字符(\0)和其他控制字符
sub munge_null {

    # 空字符清理方法 - 从字符串中移除控制字符
    my $text = shift || return;

    # 移除所有控制字符
    $text =~ s/[[:cntrl:]]//g;
    return $text;
}

=item munge_e_type()

Takes an OID and return the object name if the right MIB is loaded.

=cut

sub munge_e_type {

    # 实体类型格式化方法 - 获取OID并返回对象名称（如果加载了正确的MIB）
    my $oid = shift;
    return unless $oid;

    # 如果OID以.0开头，直接返回
    return $oid if $oid =~ m/^\.0/;

    # 尝试翻译OID为对象名称
    my $name = &SNMP::translateObj($oid);
    return $name if defined($name);
    return $oid;
}

=back

=head2 Internally Used Functions

=over

=item resolve_desthost()

Takes the SNMP::Session C<DestHost> argument and determines if it is an
'IPv4' or 'IPv6' host. 'IPv6' hosts are prefixed with the C<udp6:>
C<transport-specifier> as required by the underlying C<Net-SNMP> library.
If unable to determine the type of address or resolve a DNS name, dies with
C<croak>.

=cut

sub resolve_desthost {

    # 目标主机解析方法 - 解析目标主机地址，处理IPv4和IPv6
    my $desthost = shift;

    # 如果有IPv6传输指定符，则移除它
    $desthost =~ s/^(?:udp6:|udpv6:|udpipv6:)//x;

    my $ip = NetAddr::IP::Lite->new($desthost);

    # 根据IP地址类型返回相应格式
    if ( $ip and $ip->bits == 32 ) {
        return $ip->addr;
    }
    elsif ( $ip and $ip->bits == 128 ) {
        return 'udp6:' . $ip->addr;
    }
    else {
        croak "Unable to resolve DestHost: $desthost to an IP\n";
    }
}

=item $info->init()

Used internally.  Loads all entries in %MIBS.

=cut

sub init {

    # 初始化方法 - 内部使用，加载%MIBS中的所有条目
    # 初始化SNMP MIB库，加载所需的MIB文件
    my $self = shift;

    # 获取MIB目录（如果提供）
    # 从对象中获取自定义MIB目录列表
    my $mibdirs = $self->{mibdirs} || [];

    # SNMP::initMib和SNMP::addMibDirs都查找一些初始MIB
    # 所以如果我们不使用Net-SNMP配置文件，我们需要在这些调用之前指定MIB的位置

    # 如果指定了IgnoreNetSNMPConf，则忽略snmp.conf和snmp.local.conf文件
    # 清空SNMP配置文件路径环境变量
    local $ENV{'SNMPCONFPATH'} = '' if $self->{IgnoreNetSNMPConf};

    # 如果我们不从配置文件中获取MIBDIRS，则需要提供MIBDIRS
    # 设置MIB目录环境变量
    my $mibdir = join( ':', @$mibdirs );
    local $ENV{'MIBDIRS'} = "$mibdir" if $self->{IgnoreNetSNMPConf};

    # 初始化MIB
    # 调用Net-SNMP的MIB初始化函数
    SNMP::initMib;

    # 检查Net-SNMP版本并处理已知问题
    my $version = $SNMP::VERSION;
    my ( $major, $minor, $rev ) = split( '\.', $version );

    if ( $major < 5 ) {

        # 在4.2.0下似乎可以工作
    }
    elsif ( $major == 5 and $minor == 0 and $rev < 2 ) {
        carp("Net-SNMP 5.0.1 seems to be rather buggy. Upgrade.\n");

        # 这是net-snmp 5.0.1 perl模块中的一个bug
        # 参见 http://groups.google.com/groups?th=47aed6bf7be6a0f5
        SNMP::init_snmp("perl");
    }

    # 添加MIB目录
    foreach my $d (@$mibdirs) {
        next unless -d $d;
        print "SNMP::Info::init() - Adding new mibdir:$d\n"
            if $self->debug() > 1;
        SNMP::addMibDirs($d);
    }

    # 加载所有MIB模块
    my $mibs = $self->mibs();

    foreach my $mib ( keys %$mibs ) {

        #print "SNMP::Info::init() - Loading mib:$mib\n" if $self->debug();
        SNMP::loadModules("$mib");

        # 验证MIB是否成功加载
        unless ( defined $SNMP::MIB{ $mibs->{$mib} } ) {
            croak "The $mib did not load. See README for $self->{class}\n";
        }
    }
    return;
}

=item $info->args()

Returns a reference to the argument hash supplied to SNMP::Session

=cut

sub args {

    # 参数访问方法 - 返回提供给SNMP::Session的参数哈希引用
    my $self = shift;
    return $self->{args};
}

=item $info->class()

Returns the class name of the object.

=cut

sub class {

    # 类名访问方法 - 返回对象的类名
    my $self = shift;
    return $self->{class};
}

=item $info->error_throw(error message)

Stores the error message for use by $info->error()

If $info->debug() is true, then the error message is carped too.

=cut

sub error_throw {

    # 错误抛出方法 - 存储错误消息供$info->error()使用
    my $self  = shift;
    my $error = shift;

    return unless defined $error;
    $self->{error} = $error;

    # 如果启用了调试，则输出错误消息
    if ( $self->debug() ) {
        $error =~ s/\n+$//;
        carp($error);
    }
    return;
}

=item $info->funcs()

Returns a reference to the %FUNCS hash.

=cut

sub funcs {

    # 函数访问方法 - 返回%FUNCS哈希的引用
    my $self = shift;
    return $self->{funcs};
}

=item $info->globals()

Returns a reference to the %GLOBALS hash.

=cut

sub globals {

    # 全局变量访问方法 - 返回%GLOBALS哈希的引用
    my $self = shift;
    return $self->{globals};
}

=item $info->mibs()

Returns a reference to the %MIBS hash.

=cut

sub mibs {

    # MIB访问方法 - 返回%MIBS哈希的引用
    my $self = shift;
    return $self->{mibs};
}

=item $info->munge()

Returns a reference of the %MUNGE hash.

=cut

sub munge {

    # 格式化访问方法 - 返回%MUNGE哈希的引用
    my $self = shift;
    return $self->{munge};
}

=item $info->nosuch()

Returns NoSuch value set or not in new()

=cut

sub nosuch {

    # NoSuch访问方法 - 返回在new()中设置或未设置的NoSuch值
    my $self = shift;
    return $self->{nosuch};
}

=item $info->session()

Gets or Sets the SNMP::Session object.

=cut

sub session {

    # 会话访问方法 - 获取或设置SNMP::Session对象
    my $self = shift;
    $self->{sess} = $_[0] if @_;
    return $self->{sess};
}

=item $info->store(new_store)

Returns or sets hash store for Table functions.

Store is a hash reference in this format :

$info->store = { attribute => { iid => value , iid2 => value2, ... } };

=cut

sub store {

    # 存储访问方法 - 返回或设置表函数的哈希存储
    my $self = shift;
    $self->{store} = $_[0] if @_;
    return $self->{store};
}

=item $info->_global()

Used internally by AUTOLOAD to create dynamic methods from %GLOBALS or a
single instance MIB Leaf node name from a loaded MIB.

Example: $info->name() on the first call dispatches to AUTOLOAD() which
calls $info->_global('name') creating the method name().

These methods return data as a scalar.

=cut

sub _global {

    # 全局方法生成器 - 内部使用，由AUTOLOAD创建从%GLOBALS或单个实例MIB叶节点名称的动态方法
    my $method = shift;
    my $oid    = shift;

    return sub {
        my $self = shift;

        my $sess = $self->session();
        return unless defined $sess;

        # 检查方法类型
        my $load = $method =~ /^load/;
        my $raw  = $method =~ /raw$/;

        # 提取属性名称
        my $attr = $method;
        $attr =~ s/^(load|orig)_//;
        $attr =~ s/_raw$//;

        # 除非正在加载，否则返回缓存数据
        # 我们现在以原始格式存储，所以在返回前进行格式化
        # 除非期望原始数据
        if ( exists $self->{"_$attr"} && !$load ) {
            my $val = $self->{"_$attr"};

            if ( !$raw ) {
                return $self->_munge( $attr, $val );
            }
            else {
                return $val;
            }
        }

        # 离线模式检查
        if ( $self->{Offline} ) {
            $self->error_throw(
                "SNMP::Info::_global: Offline but $attr is not in cache\n");
            return;
        }

        # 调试信息输出
        if ( $self->debug() ) {

            # 获取MIB模块和叶节点名称以及OID
            my $qual_leaf = SNMP::translateObj( $oid, 0, 1 ) || '';
            print "SNMP::Info::_global $method : $qual_leaf : $oid\n";
        }

        # 执行SNMP GET操作
        # 获取单个标量值（如sysName、sysUpTime等）
        my $val = $sess->get($oid);

        # 标记为已获取，即使下面失败，我们也不想继续失败
        # 这防止了重复的SNMP调用
        $self->{"_$attr"} = undef;

        # 错误处理 - 检查SNMP会话错误
        if ( $sess->{ErrorStr} ) {
            $self->error_throw(
                "SNMP::Info::_global($method) $sess->{ErrorStr}");
            return;
        }

        # 处理SNMP错误响应
        if ( defined $val and $val eq 'NOSUCHOBJECT' ) {
            $self->error_throw("SNMP::Info::_global($method) NOSUCHOBJECT");
            return;
        }

        if ( defined $val and $val eq 'NOSUCHINSTANCE' ) {
            $self->error_throw("SNMP::Info::_global($method) NOSUCHINSTANCE");
            return;
        }

        # 保存缓存值 - 避免重复的SNMP调用
        $self->_cache( $attr, $val );

        # 数据格式化 - 将原始SNMP数据转换为人类友好格式
        if ( !$raw ) {
            $val = $self->_munge( $attr, $val );
        }

        return $val;
    }
}

=item $info->_set(attr,val,iid,type)

Used internally by set_multi() to run an SNMP set command.  When run
clears attr cache.

Attr can be passed as either a scalar or a reference to an array or array
of arrays when used with set_multi().

Example:  $info->set_name('dog',3) uses autoload to resolve to
$info->_set('name','dog',3);

=cut

sub _set {

    # 设置方法 - 内部使用，由set_multi()运行SNMP set命令，运行时清除attr缓存
    my ( $self, $attr, $val, $iid, $type ) = @_;
    my $varbind_list_ref;

    # 处理单个属性或属性数组
    if ( !ref($attr) ) {
        $varbind_list_ref = [ [ $attr, $iid, $val, $type ] ];
    }
    elsif ( ref($attr) =~ /ARRAY/ ) {
        $varbind_list_ref = [$attr];
        $varbind_list_ref = $attr if ref( $$attr[0] ) =~ /ARRAY/;
    }
    else {
        $self->error_throw("SNMP::Info::_set - Failed. Invalid arguments");
        return;
    }

    # 获取会话和函数/全局变量引用
    my $sess = $self->session();
    return unless defined $sess;

    my $funcs   = $self->funcs();
    my $globals = $self->globals();

    # 处理每个变量列表
    foreach my $var_list (@$varbind_list_ref) {
        my $list_attr = $var_list->[0];
        my $list_iid  = $var_list->[1];
        my $list_val  = $var_list->[2];

        # 为调试语句移除$list_val中的非打印字符
        $list_val =~ s/\W//;

        # 对于没有提供实例的标量，实例为0
        $var_list->[1] = $list_iid = defined $list_iid ? $list_iid : '0';

        # 查找OID - 将属性名转换为SNMP OID
        my $oid = undef;

        # 尝试从不同来源查找OID
        # 1. 直接从MIB中查找（如'sysContact'）
        $oid = $list_attr if SNMP::translateObj($list_attr);

        # 2. 从全局变量哈希中查找
        $oid = $globals->{$list_attr} if defined $globals->{$list_attr};

        # 3. 从函数哈希中查找
        $oid = $funcs->{$list_attr} if defined $funcs->{$list_attr};

        # 如果找不到OID，抛出错误
        unless ( defined $oid ) {
            $self->error_throw(
                "SNMP::Info::_set($list_attr,$list_val) - Failed to find $list_attr in \%GLOBALS or \%FUNCS or loaded MIB."
            );
            return;
        }

        # 检查完全限定的属性 - 处理MIB模块前缀
        if ( $oid =~ /__/ ) {
            $oid =~ s/__/::/;    # 将双下划线转换为双冒号
            $oid =~ s/_/-/g;     # 将下划线转换为连字符
        }

        $var_list->[0] = $oid;

        # 调试输出和清除缓存
        $self->debug()
            and print
            "SNMP::Info::_set $list_attr.$list_iid ($oid.$list_iid) = $list_val\n";
        delete $self->{"_$list_attr"};
    }

    # 执行SNMP SET操作
    # 这是实际的SNMP写操作，需要设备支持读写权限
    my $rv = $sess->set($varbind_list_ref);

    # 错误处理 - 检查SNMP SET操作是否成功
    if ( $sess->{ErrorStr} ) {
        $self->error_throw("SNMP::Info::_set $sess->{ErrorStr}");
        return;
    }

    return $rv;
}

=item $info->_make_setter(val,iid)

Used internally by AUTOLOAD to create dynamic methods from either %GLOBALS,
%FUNCS, or a valid mib leaf from a loaded MIB which runs an SNMP set command.
When run clears the attribute cache.

Example:  $info->set_name('dog',3) dispatches to autoload to resolve to
$info->_set('name','dog',3) and _make_setter creates the set_name() method.

=cut

sub _make_setter {

    # 设置器生成方法 - 内部使用，为SNMP SET操作创建动态方法
    my $method = shift;
    my $oid    = shift;

    return sub {
        my $self = shift;
        my $val  = shift;
        my $iid  = shift;

        my $set_oid = $oid;
        my $globals = $self->globals();
        my $attr    = $method;
        $attr =~ s/^set_//;    # 移除'set_'前缀获取属性名

        # 处理全局变量中的实例ID
        # 如果OID包含实例ID（以数字结尾），则提取它
        if ( defined $globals->{$attr} && $globals->{$attr} =~ /(\.\d+$)/ ) {
            $iid = $1;
            $set_oid =~ s/$iid//;    # 从OID中移除实例ID
        }

        # 如果没有实例ID，则默认为.0（标量对象）
        $iid = defined $iid ? $iid : '.0';

        # 确保实例ID以点开头
        $iid = ".$iid" unless $iid =~ /^\./;

        my $sess = $self->session();
        return unless defined $sess;

        # 构建完整的OID（基础OID + 实例ID）
        $set_oid .= "$iid";

        # 调试输出和清除缓存
        $self->debug()
            and print "SNMP::Info::_set $method$iid ($set_oid) = $val\n";
        delete $self->{"_$attr"};

        # 执行SNMP SET操作
        # 这是实际的SNMP写操作，需要设备支持读写权限
        my $rv = $sess->set( $set_oid, $val );

        # 错误处理 - 检查SNMP SET操作是否成功
        if ( $sess->{ErrorStr} ) {
            $self->error_throw("SNMP::Info::_set $sess->{ErrorStr}");
            return;
        }
        return $rv;
    }
}

=item $info->set_multi(arrayref)

Used to run an SNMP set command on several new values in the one request.
Returns the result of $info->_set(method).

Pass either a reference to a 4 element array [<obj>, <iid>, <val>, <type>] or
a reference to an array of 4 element arrays to specify multiple values.

    <obj> - One of the following forms:
        1) leaf identifier (e.g., C<'sysContact'>)
        2) An entry in either %FUNCS, %GLOBALS (e.g., 'contact')
    <iid> - The dotted-decimal, instance identifier. For scalar MIB objects
             use '0'
    <val>  - The SNMP data value being set (e.g., 'netdisco')
    <type> - Optional as the MIB should be loaded.

If one of the set assignments is invalid, then the request will be rejected
without applying any of the new values - regardless of the order they appear
in the list.

Example:
    my $vlan_set = [
        ['qb_v_untagged',"$old_vlan_id","$old_untagged_portlist"],
        ['qb_v_egress',"$new_vlan_id","$new_egress_portlist"],
        ['qb_v_egress',"$old_vlan_id","$old_egress_portlist"],
        ['qb_v_untagged',"$new_vlan_id","$new_untagged_portlist"],
        ['qb_i_vlan',"$port","$new_vlan_id"],
    ];

    $info->set_multi($vlan_set);

=cut

sub set_multi {

    # 多重设置方法 - 执行多个SNMP SET操作
    my $self = shift;

    return $self->_set(@_);
}

=item $info->load_all()

Debugging routine.  This does not include any overridden method or method
implemented by subroutine.

Runs $info->load_METHOD() for each entry in $info->funcs();

Returns $info->store() -- See store() entry.

Note return value has changed since version 0.3

=cut

sub load_all {

    # 加载所有方法 - 调试例程，为$info->funcs()中的每个条目运行$info->load_METHOD()
    my $self = shift;
    my $sess = $self->session();
    return unless defined $sess;

    my $funcs = $self->funcs();

    # 为每个函数运行load_方法
    foreach my $attrib ( keys %$funcs ) {
        $attrib = "load_$attrib";
        $self->$attrib();
    }

    # 标记为已加载所有数据
    $self->{_all}++;

    return unless defined wantarray;

    return $self->store();
}

=item $info->all()

Runs $info->load_all() once then returns $info->store();

Use $info->load_all() to reload the data.

Note return value has changed since version 0.3

=cut

sub all {

    # 全部数据方法 - 运行$info->load_all()一次然后返回$info->store()
    my $self = shift;
    my $sess = $self->session();
    return unless defined $sess;

    # 如果尚未加载所有数据，则加载
    $self->load_all() unless defined $self->{_all};

    return $self->store();
}

=item $info->_load_attr()

Used internally by AUTOLOAD to create dynamic methods from %FUNCS
or a MIB Leaf node name contained within a table of a loaded MIB.

Supports partial table fetches and single instance table fetches.
See L<SNMP::Info/"Partial Table Fetches">.

These methods return data as a reference to a hash.

=cut

sub _load_attr {

    # 属性加载方法 - 内部使用，由AUTOLOAD从%FUNCS或MIB表叶节点名称创建动态方法
    my $method = shift;
    my $oid    = shift;

    return sub {
        my $self    = shift;
        my $partial = shift;

        my $sess = $self->session();
        return unless defined $sess;

        my $ver = $self->snmp_ver();

        # 检查方法类型
        my $load = $method =~ /^load/;
        my $raw  = $method =~ /raw$/;

        # 提取属性名称
        my $attr = $method;
        $attr =~ s/^(load|orig)_//;
        $attr =~ s/_raw$//;

        # 除非正在加载或部分加载，否则返回缓存数据
        # 我们现在以原始格式存储，所以在返回前进行格式化
        # 除非期望原始数据
        return $self->_show_attr( $attr, $raw )
            if ( defined $self->{"_${attr}"}
            && !$load
            && !defined $partial );

        # 离线模式检查
        if ( $self->{Offline} ) {
            $self->error_throw(
                "SNMP::Info::_load_attr: Offline but $attr is not in cache\n"
            );
            return;
        }

        # 我们想要限定的叶节点名称，这样我们就可以
        # 在私有叶节点命名冲突的情况下指定模块（MIB）
        # 例如：ALTEON-TIGON-SWITCH-MIB::agSoftwareVersion
        # 和 ALTEON-CHEETAH-SWITCH-MIB::agSoftwareVersion
        # translateObj的第三个参数指定模块前缀

        my $qual_leaf = SNMP::translateObj( $oid, 0, 1 ) || '';

        # 我们仍然只想要叶节点，因为在部分获取的情况下，SNMP get可能会在返回时剥离模块部分
        # 我们需要匹配以确保我们在getnext请求期间没有离开表

        my ($leaf) = $qual_leaf =~ /::(.+)$/;

        # 如果我们无法翻译，我们只会有一个OID
        $leaf = $oid unless defined $leaf;

        # 调试输出
        $self->debug()
            and print "SNMP::Info::_load_attr $method : $qual_leaf",
            defined $partial ? "($partial)" : '', " : $oid",
            defined $partial ? ".$partial"  : '', "\n";

        my $var = SNMP::Varbind->new( [ $qual_leaf, $partial ] );

        # 所以使用SNMP v.1的设备不应该提供SNMP2的数据，但大多数都这样做
        # Net-SNMP，非常精确，会告诉你设备的SNMP OID不存在
        # 他们有一个RetryNoSuch标志，用于get()操作，但不用于getnext()
        # 我们通常设置这个标志，如果我们使用V1，即使我们得到其中一个，也让我们尝试获取数据

        my $localstore = undef;
        my $errornum   = 0;
        my %seen       = ();

        # 设置批量遍历参数
        # 批量遍历是SNMPv2c/v3的高效数据获取方式，可以一次获取多个OID
        my $vars = [];
        my $bulkwalk_no
            = $self->can('bulkwalk_no') ? $self->bulkwalk_no() : 0;
        my $bulkwalk_on  = defined $self->{BulkWalk} ? $self->{BulkWalk} : 1;
        my $can_bulkwalk = $bulkwalk_on && !$bulkwalk_no;
        my $repeaters    = $self->{BulkRepeaters} || $REPEATERS;
        my $bulkwalk     = $can_bulkwalk && $ver != 1;
        my $loopdetect
            = defined $self->{LoopDetect} ? $self->{LoopDetect} : 1;

        if ( defined $partial ) {

            # 尝试GET，以防部分是叶节点OID
            # 希望只有在我们知道OID足够长时才这样做
            # 实现这需要大量的MIB处理
            my $try = $sess->get($var);
            $errornum = $sess->{ErrorNum};
            if ( defined($try) && $errornum == 0 && $try !~ /^NOSUCH/ ) {
                $var->[2] = $try;
                $vars     = [$var];
                $bulkwalk = 1;        # 伪造批量遍历返回
            }

            # 我们希望为getnext请求执行下面的while循环
            if (    $ver == 1
                and $sess->{ErrorNum}
                and $sess->{ErrorStr} =~ /nosuch/i )
            {
                $errornum = 0;
            }
        }

        # 使用批量遍历（如果可能），因为它更快
        # 批量遍历可以一次获取多个连续的OID，比逐个GETNEXT更高效
        if ( $bulkwalk && @$vars == 0 ) {
            ($vars) = $sess->bulkwalk( 0, $repeaters, $var );
            if ( $sess->{ErrorNum} ) {
                $self->error_throw(
                    "SNMP::Info::_load_attr: BULKWALK " . $sess->{ErrorStr},
                    "\n" );
                return;
            }
        }

        # 主数据获取循环 - 遍历SNMP表数据
        while ( !$errornum ) {
            if ($bulkwalk) {

                # 从批量遍历结果中获取下一个变量
                $var = shift @$vars or last;
            }
            else {
                # 使用GETNEXT而不是批量遍历（SNMPv1或禁用批量遍历时）
                $sess->getnext($var);
                $errornum = $sess->{ErrorNum};
            }

            if ( $self->debug() > 1 ) {
                use Data::Dumper;
                print "SNMP::Info::_load_attr $method : leaf = $oid , var = ",
                    Dumper($var);
            }

            # 检查是否已离开请求的子树
            # 确保我们仍在正确的MIB表中，避免获取无关数据
            last if $var->[0] !~ /$leaf$/;
            my $iid = $var->[1];    # 实例标识符（Instance ID）
            my $val = $var->[2];    # 实际值

            unless ( defined $iid ) {
                $self->error_throw(
                    "SNMP::Info::_load_attr: $method not here");
                next;
            }

            # Check to make sure we are still in partial land
            if (    defined $partial
                and $iid !~ /^$partial$/
                and $iid !~ /^$partial\./ )
            {
                $self->debug()
                    and print "$iid makes us leave partial land.\n";
                last;
            }

           # Check if last element, V2 devices may report ENDOFMIBVIEW even if
           # instance or object doesn't exist.
            if ( $val eq 'ENDOFMIBVIEW' ) {
                last;
            }

            # Similarly for SNMPv1 - noSuchName return results in both $iid
            # and $val being empty strings.
            if ( $val eq '' and $iid eq '' ) {
                last;
            }

         # Another check for SNMPv1 - noSuchName return may results in an $iid
         # we've already seen and $val an empty string.  If we don't catch
         # this here we erroneously report a loop below.
            if ( defined $seen{$iid} and $seen{$iid} and $val eq '' ) {
                last;
            }

            # 环路检测 - 防止无限循环
            if ($loopdetect) {

                # 检查是否已经见过这个IID（循环检测）
                # 某些设备可能返回重复的OID，导致无限循环
                if ( defined $seen{$iid} and $seen{$iid} ) {
                    $self->error_throw("Looping on: $method iid:$iid. ");
                    last;
                }
                else {
                    $seen{$iid}++;
                }
            }

            if ( $val eq 'NOSUCHOBJECT' ) {
                $self->error_throw(
                    "SNMP::Info::_load_attr: $method :  NOSUCHOBJECT");
                next;
            }
            if ( $val eq 'NOSUCHINSTANCE' ) {
                $self->error_throw(
                    "SNMP::Info::_load_attr: $method :  NOSUCHINSTANCE");
                next;
            }

            # 将数据存储到本地存储中
            $localstore->{$iid} = $val;

        }

        # 如果不是部分数据获取，则缓存数据
        # 缓存可以避免重复的SNMP调用，提高性能
        if ( !defined $partial ) {
            $self->_cache( $attr, $localstore );
        }

        # 数据格式化处理
        # 将原始SNMP数据转换为人类友好的格式
        if ( !$raw ) {
            $localstore = $self->_munge( $attr, $localstore );
        }

        return $localstore;
    }
}

=item $info->_show_attr()

Used internally by AUTOLOAD to return data called by methods listed in %FUNCS.

=cut

sub _show_attr {

    # 属性显示方法 - 内部使用，显示属性数据，可选择原始或格式化输出
    my $self = shift;
    my $attr = shift;
    my $raw  = shift;

    my $store = $self->store();

    if ( !$raw ) {
        my $localstore = $store->{$attr};
        return $self->_munge( $attr, $localstore );
    }
    else {
        return $store->{$attr};
    }
}

=item $info->snmp_connect_ip(ip)

Returns true or false based upon snmp connectivity to an IP.

=cut

sub snmp_connect_ip {

    # SNMP连接测试方法 - 测试到指定IP地址的SNMP连接性
    my $self = shift;
    my $ip   = shift;
    my $ver  = $self->snmp_ver();
    my $comm = $self->snmp_comm();

    return if $self->{Offline};

    $ip = resolve_desthost($ip);
    return if ( $ip eq '0.0.0.0' ) or ( $ip =~ /^127\./ );

    # Create session object
    my $snmp_test = SNMP::Session->new(
        'DestHost'  => $ip,
        'Community' => $comm,
        'Version'   => $ver
    );

    # No session object created
    unless ( defined $snmp_test ) {
        return;
    }

    # Session object created but SNMP connection failed.
    my $sess_err = $snmp_test->{ErrorStr} || '';
    if ($sess_err) {
        return;
    }

    # Try to get some data from IP
    my $layers = $snmp_test->get('sysServices.0');

    $sess_err = $snmp_test->{ErrorStr} || '';
    if ($sess_err) {
        return;
    }

    return 1;
}

=item modify_port_list(portlist,offset,replacement)

Replaces the specified bit in a port_list array and
returns the packed bitmask

=cut

sub modify_port_list {

    # 端口列表修改方法 - 修改端口列表中的特定偏移位置
    my ( $self, $portlist, $offset, $replacement ) = @_;

    print "Original port list: @$portlist \n" if $self->debug();
    @$portlist[$offset] = $replacement;

    # Some devices do not populate the portlist with all possible ports.
    # If we have lengthened the list fill all undefined elements with zero.
    foreach my $item (@$portlist) {
        $item = '0' unless ( defined($item) );
    }
    print "Modified port list: @$portlist \n" if $self->debug();

    return pack( "B*", join( '', @$portlist ) );
}

=item $info->_cache(attr, data)

Cache retrieved data so that if it's asked for again, we use the cache instead
of going back to Net-SNMP. Data is cached inside the blessed hashref C<$self>.

Accepts the leaf and value (scalar, or hashref for a table). Does not return
anything useful.

=cut

sub _cache {

    # 缓存方法 - 内部使用，缓存检索到的数据以避免重复的Net-SNMP调用
    # 实现数据缓存机制，提高性能并减少网络请求
    my $self = shift;
    my ( $attr, $data ) = @_;
    my $store = $self->store();

    # 如果数据是哈希引用（表数据）
    if ( ref {} eq ref $data ) {

        # 检查缓存标志是否为数字
        if ( !Scalar::Util::looks_like_number( $self->{"_${attr}"} ) ) {

            # https://github.com/netdisco/snmp-info/issues/464
            # 可能被设置了两次，第一次获取$data？？
            $self->{"_${attr}"} = 0;
        }

        # 增加缓存计数
        $self->{"_${attr}"}++;

        # 将数据存储到存储哈希中
        $store->{$attr} = $data;
    }
    else {
        # 标量数据直接存储
        $self->{"_$attr"} = $data;
    }
}

=item $info->_munge(attr, data)

Raw data returned from Net-SNMP might not be formatted correctly or might have
platform-specific bugs or mistakes. The MUNGE feature of SNMP::Info allows for
fixups to take place.

Accepts the leaf and value (scalar, or hashref for a table) and returns the raw
or the munged data, as appropriate. That is, you do not need to know whether
MUNGE is installed, and it's safe to call this method regardless.

=cut

sub _munge {

    # 数据格式化方法 - 内部使用，对原始SNMP数据进行格式化处理
    # 将SNMP原始数据转换为人类友好的格式
    my $self = shift;
    my ( $attr, $data ) = @_;
    my $munge = $self->munge();

    # 如果没有定义格式化函数，直接返回原始数据
    return $data unless defined $munge->{$attr};

    # 如果数据是哈希引用（表数据）
    if ( ref {} eq ref $data ) {
        my $subref = $munge->{$attr};
        my %munged;

        # 遍历哈希中的每个键值对，对每个值进行格式化
        foreach my $key ( keys %$data ) {
            my $value = $data->{$key};
            next unless defined $value;
            $munged{$key} = $subref->($value);
        }
        return \%munged;
    }
    else {
        # 标量数据直接格式化
        return unless $data;
        my $subref = $munge->{$attr};
        return $subref->($data);
    }
}

=item _validate_autoload_method(method)

Used internally by AUTOLOAD to validate that a dynamic method should be
created.  Returns the OID of the MIB leaf node the method will get or set.

=over

=item 1. Returns unless method is listed in %FUNCS, %GLOBALS, or is MIB Leaf
node name in a loaded MIB for given class.

=item 2. Translates the MIB Leaf node name to an OID.

=item 3. Checks to see if the method access type is allowed for the resolved
OID.  Write access for set_ methods, read access for others.

=back

=cut

sub _validate_autoload_method {

    # 自动加载方法验证 - 内部使用，验证自动加载方法的有效性
    my $self   = shift;
    my $method = shift;

    # 检查是否为设置方法
    my $setter = $method =~ /^set/;
    my $attr   = $method;

    # 提取基础属性名（移除前缀和后缀）
    $attr =~ s/^(load|set|orig)_//;
    $attr =~ s/_raw$//;

    my $globals = $self->globals();
    my $funcs   = $self->funcs();

    # 查找MIB叶节点名称
    # 优先级：全局变量 > 函数 > 原始方法名
    my $leaf_name = $globals->{$attr} || $funcs->{$attr} || $attr;

    # 检查完全限定的MIB名称
    if ( $leaf_name =~ /__/ ) {
        $leaf_name =~ s/__/::/;    # 将双下划线转换为双冒号
        $leaf_name =~ s/_/-/g;     # 将下划线转换为连字符
    }

    # 离线模式检查 - 如果离线且数据在缓存中，则允许访问
    if ( $self->{Offline} ) {
        return [ 1, ( exists $self->{store}->{$method} ? 1 : 0 ) ];
    }

    # 延迟加载传统RFC1213-MIB（仅在需要时）
    # 这是为了向后兼容性，避免不必要的MIB加载
    SNMP::loadModules('RFC1213-MIB')
        if $leaf_name =~ m/^(?:RFC1213-MIB::|ipr_|ipRoute)/
        and not SNMP::translateObj($leaf_name);

    # 将MIB叶节点名称转换为OID
    my $oid = SNMP::translateObj($leaf_name);

    # 如果已经是数字OID格式，直接使用
    if ( $leaf_name =~ /^[.]?\d[\.\d]+$/ ) {
        $oid = $leaf_name;
    }

    # 如果无法解析OID，则方法无效
    unless ( defined $oid ) {
        print
            "SNMP::Info::_validate_autoload_method($leaf_name) Unable to resolve method.\n"
            if $self->debug();
        return;
    }

    # 验证操作权限 - 检查是否有适当的访问权限
    my $access = '';

    # 防止自动创建，检查MIB叶节点是否存在
    if ( exists $SNMP::MIB{$oid} ) {
        $access = $SNMP::MIB{$oid}{'access'} || '';
    }

    # 访问权限检查
    # 对于SET操作，需要Write或Create权限
    # 对于GET操作，不能是NoAccess
    if ( $access && ( $method =~ /^set/ && $access !~ /Write|Create/ )
        || ( $method !~ /^set/ && $access eq 'NoAccess' ) )
    {
        print
            "SNMP::Info::_validate_autoload_method($attr : $oid) Not accessible for requested operation.\n"
            if $self->debug();
        return;
    }

    my $table_leaf = 0;

    # 表叶节点检测 - 这是一个昂贵的检查
    # 我们假设funcs和globals哈希中的任何内容都是已知的
    # 只有实际的MIB叶节点才需要检查MIB
    # 如果叶节点的父节点有索引，则它包含在表中
    if ( $funcs->{$attr} ) {
        $table_leaf = 1;
    }
    elsif ( !$globals->{$attr} ) {

        # 防止自动创建，检查MIB结构
        if (   exists $SNMP::MIB{$oid}
            && exists $SNMP::MIB{$oid}{'parent'}
            && exists $SNMP::MIB{$oid}{'parent'}{'indexes'}
            && defined $SNMP::MIB{$oid}{'parent'}{'indexes'}
            && scalar( @{ $SNMP::MIB{$oid}{'parent'}{'indexes'} } ) > 0 )
        {
            $table_leaf = 1;
        }
    }

    # Tag on .0 for %GLOBALS and single instance MIB leafs unless
    # the leaf ends in a digit or we are going to use for a set operation
    if ( $table_leaf == 0 && ( $globals->{$attr} || $leaf_name ne $oid ) ) {

        unless ( $leaf_name =~ /\d$/ || $setter ) {
            $oid .= ".0";
        }
    }

    my $return = [ $oid, $table_leaf ];
    return $return;
}

=item $info->can()

Overrides UNIVERSAL::can() so that objects will correctly report their
capabilities to include dynamic methods generated at run time via AUTOLOAD.

Calls parent can() first to see if method exists, if not validates that a
method should be created then dispatches to the appropriate internal method
for creation.

Returns undef if the method does not exist and can not be created.

=cut

sub can {

    # 方法检查方法 - 检查方法是否存在或可以被创建
    my $self   = shift;
    my $method = shift;

    # use results of parent can()
    return $self->SUPER::can($method) if $self->SUPER::can($method);

    return if $method eq 'CARP_TRACE';

    my $validated = $self->_validate_autoload_method($method);
    return unless $validated;

    my ( $oid, $table ) = @$validated;

    # _validate_autoload_method validates, so we need to check for
    # set_ , funcs, table leafs, and everything else goes to _global
    my $funcs = $self->funcs();

    # 处理方法前缀和后缀 - 提取基础方法名
    my $base_method = $method;
    $base_method =~ s/^(load|orig)_//;    # 移除load_或orig_前缀
    $base_method =~ s/_raw$//;            # 移除_raw后缀

    no strict 'refs';                     ## no critic (ProhibitNoStrict )

    # 动态方法创建策略
    # 我们可以在这里为全局变量或函数添加load_/orig_/_raw替代方案到符号表
    # 但由于它们在主代码库中使用不频繁，我们只在调用时创建
    # 而不是用永远不会被调用的条目污染符号表

    # Between 2012-2020 we actually added the methods generated below to the
    # symbol table, but they were global to the SNMP::Info class, while
    # methods for different device classes may point to different SNMP
    # objects. This made interacting with multiple device types from a single
    # script somewhat unreliable.

    # 根据方法类型选择适当的创建器
    # 检查是否为设置方法（以set_开头）
    if ( $method =~ /^set_/ ) {

        # 创建SNMP SET操作的方法
        return _make_setter( $method, $oid, @_ );
    }

    # 检查是否为表方法（在%FUNCS中定义或为表叶节点）
    elsif ( defined $funcs->{$base_method} || $table ) {

        # 创建表数据加载方法
        return _load_attr( $method, $oid, @_ );
    }
    else {
        # 默认为全局标量方法
        return _global( $method, $oid );
    }
}

=back

=head2 AUTOLOAD

Each entry in either %FUNCS, %GLOBALS, or MIB Leaf node names present in
loaded MIBs are used by AUTOLOAD() to create dynamic methods.

=over

=item 1. Returns unless method is listed in %FUNCS, %GLOBALS, or is a MIB
Leaf node name in a loaded MIB for given class.

=item 2. If the method exists in %GLOBALS or is a single instance MIB Leaf
node name from a loaded MIB, _global() generates the method.

=item 3. If a set_ prefix is present _make_setter() generates the method.

=item 4. If the method exists in %FUNCS or is a MIB Leaf node name contained
within a table from a loaded MIB, _load_attr() generates the method.

=item 5. A load_ prefix forces reloading of data and does not use cached data.

=item 6. A _raw suffix returns data ignoring any munge routines.

=back

Override any dynamic method listed in %GLOBALS, %FUNCS, or MIB Leaf node
name a by creating a subroutine with the same name.

For example to override $info->name() create `` sub name {...}'' in your
subclass.

=cut

sub AUTOLOAD {

    # 自动加载方法 - 处理动态方法创建和错误处理
    # 当调用不存在的方法时，自动创建相应的SNMP查询方法
    my $self = shift;
    my ($sub_name) = $AUTOLOAD =~ /::([a-zA-Z0-9_-]+)$/;

    # 忽略Carp模块的内部调用
    return if $sub_name eq 'CARP_TRACE';

    # SNMP::Info子类中函数调用的拼写错误会变成对非方法的AUTOLOAD请求
    # 虽然这已被弃用，但我们仍会被调用，所以报告一个不那么令人困惑的错误
    if ( ref($self) !~ /SNMP::Info/ ) {

        # croak报告一个级别太高，die在这里报告
        # 我真的想得到可能有拼写错误的地方，但perl不让我这样做
        croak(
            "SNMP::Info::AUTOLOAD($AUTOLOAD) called with no class (probably typo of function call to $sub_name)"
        );
    }

    # 这使我们能够对AUTOLOAD方法和真正的OO方法使用SUPER::
    # 方法需要重命名以防止稍后插入符号表时的命名空间冲突
    if ( $AUTOLOAD =~ /SUPER::$sub_name$/ ) {
        $AUTOLOAD =~ s/SUPER::$sub_name/orig_$sub_name/;
        $sub_name = "orig_$sub_name";
    }

    # 检查方法是否存在并调用
    # can()方法会验证方法是否有效，如果有效则返回方法引用
    # 然后通过方法引用调用实际的方法实现
    # 这是动态方法创建的核心 - 如果方法不存在，can()会创建它
    return unless my $meth_ref = $self->can( $sub_name, @_ );
    return $self->$meth_ref(@_);

}

# 跳过AUTOLOAD()
sub DESTROY {

    # 析构函数 - 对象销毁时的清理工作
}

1;

=head1 COPYRIGHT AND LICENSE

Changes from SNMP::Info Version 0.7 and on are:
Copyright (c) 2003-2010 Max Baker and SNMP::Info Developers
All rights reserved.

Original Code is:
Copyright (c) 2002-2003, Regents of the University of California
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

    * Redistributions of source code must retain the above copyright notice,
      this list of conditions and the following disclaimer.
    * Redistributions in binary form must reproduce the above copyright
      notice, this list of conditions and the following disclaimer in the
      documentation and/or other materials provided with the distribution.
    * Neither the name of the University of California, Santa Cruz nor the
      names of its contributors may be used to endorse or promote products
      derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

=cut
