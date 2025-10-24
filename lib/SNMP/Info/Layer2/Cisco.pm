# SNMP::Info::Layer2::Cisco - Cisco二层网络设备SNMP接口模块
# 本模块提供对Cisco二层网络设备的SNMP信息获取功能
# 支持Cisco交换机的网络管理，包括VTP、CDP、统计信息、RTT、配置、端口安全、STP扩展和聚合功能

# 版权信息
# Copyright (c) 2008 Max Baker
# All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
#     * Redistributions of source code must retain the above copyright notice,
#       this list of conditions and the following disclaimer.
#     * Redistributions in binary form must reproduce the above copyright
#       notice, this list of conditions and the following disclaimer in the
#       documentation and/or other materials provided with the distribution.
#     * Neither the name of the University of California, Santa Cruz nor the
#       names of its contributors may be used to endorse or promote products
#       derived from this software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
# ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE
# LIABLE FOR # ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
# CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
# SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
# INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
# CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
# ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
# POSSIBILITY OF SUCH DAMAGE.

package SNMP::Info::Layer2::Cisco;

use strict;
use warnings;
use Exporter;

# 导入Cisco二层相关的功能模块
use SNMP::Info::CiscoVTP;              # Cisco VTP（VLAN Trunking Protocol）功能
use SNMP::Info::CDP;                   # Cisco CDP（Cisco Discovery Protocol）功能
use SNMP::Info::CiscoStats;            # Cisco统计信息功能
use SNMP::Info::CiscoRTT;              # Cisco RTT（Round Trip Time）功能
use SNMP::Info::CiscoConfig;           # Cisco配置功能
use SNMP::Info::CiscoPortSecurity;     # Cisco端口安全功能
use SNMP::Info::CiscoStpExtensions;    # Cisco STP扩展功能
use SNMP::Info::CiscoAgg;              # Cisco聚合功能
use SNMP::Info::Layer2;                # 基础二层功能

# 定义继承关系，继承所有Cisco相关功能和基础二层功能
@SNMP::Info::Layer2::Cisco::ISA = qw/SNMP::Info::CiscoVTP SNMP::Info::CDP
    SNMP::Info::CiscoStats SNMP::Info::CiscoRTT
    SNMP::Info::CiscoConfig SNMP::Info::CiscoPortSecurity
    SNMP::Info::CiscoStpExtensions SNMP::Info::CiscoAgg
    SNMP::Info::Layer2
    Exporter/;
@SNMP::Info::Layer2::Cisco::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并基础二层和所有Cisco专用MIB
%MIBS = (
    %SNMP::Info::Layer2::MIBS,                # 基础二层MIB
    %SNMP::Info::CiscoAgg::MIBS,              # Cisco聚合MIB
    %SNMP::Info::CiscoStpExtensions::MIBS,    # Cisco STP扩展MIB
    %SNMP::Info::CiscoPortSecurity::MIBS,     # Cisco端口安全MIB
    %SNMP::Info::CiscoConfig::MIBS,           # Cisco配置MIB
    %SNMP::Info::CiscoRTT::MIBS,              # Cisco RTT MIB
    %SNMP::Info::CiscoStats::MIBS,            # Cisco统计信息MIB
    %SNMP::Info::CDP::MIBS,                   # Cisco CDP MIB
    %SNMP::Info::CiscoVTP::MIBS,              # Cisco VTP MIB
);

# 定义全局变量，合并基础二层和所有Cisco专用全局变量
%GLOBALS = (
    %SNMP::Info::Layer2::GLOBALS,                # 基础二层全局变量
    %SNMP::Info::CiscoAgg::GLOBALS,              # Cisco聚合全局变量
    %SNMP::Info::CiscoStpExtensions::GLOBALS,    # Cisco STP扩展全局变量
    %SNMP::Info::CiscoPortSecurity::GLOBALS,     # Cisco端口安全全局变量
    %SNMP::Info::CiscoConfig::GLOBALS,           # Cisco配置全局变量
    %SNMP::Info::CiscoRTT::GLOBALS,              # Cisco RTT全局变量
    %SNMP::Info::CiscoStats::GLOBALS,            # Cisco统计信息全局变量
    %SNMP::Info::CDP::GLOBALS,                   # Cisco CDP全局变量
    %SNMP::Info::CiscoVTP::GLOBALS,              # Cisco VTP全局变量
);

# 定义函数映射，合并基础二层和所有Cisco专用函数
%FUNCS = (
    %SNMP::Info::Layer2::FUNCS,                  # 基础二层函数
    %SNMP::Info::CiscoAgg::FUNCS,                # Cisco聚合函数
    %SNMP::Info::CiscoStpExtensions::FUNCS,      # Cisco STP扩展函数
    %SNMP::Info::CiscoPortSecurity::FUNCS,       # Cisco端口安全函数
    %SNMP::Info::CiscoConfig::FUNCS,             # Cisco配置函数
    %SNMP::Info::CiscoRTT::FUNCS,                # Cisco RTT函数
    %SNMP::Info::CiscoStats::FUNCS,              # Cisco统计信息函数
    %SNMP::Info::CDP::FUNCS,                     # Cisco CDP函数
    %SNMP::Info::CiscoVTP::FUNCS,                # Cisco VTP函数
);

# 定义数据转换函数，合并基础二层和所有Cisco专用转换函数
%MUNGE = (
    %SNMP::Info::Layer2::MUNGE,                  # 基础二层转换函数
    %SNMP::Info::CiscoAgg::MUNGE,                # Cisco聚合转换函数
    %SNMP::Info::CiscoStpExtensions::MUNGE,      # Cisco STP扩展转换函数
    %SNMP::Info::CiscoPortSecurity::MUNGE,       # Cisco端口安全转换函数
    %SNMP::Info::CiscoConfig::MUNGE,             # Cisco配置转换函数
    %SNMP::Info::CiscoRTT::MUNGE,                # Cisco RTT转换函数
    %SNMP::Info::CiscoStats::MUNGE,              # Cisco统计信息转换函数
    %SNMP::Info::CDP::MUNGE,                     # Cisco CDP转换函数
    %SNMP::Info::CiscoVTP::MUNGE,                # Cisco VTP转换函数
);

1;
__END__

=head1 NAME

SNMP::Info::Layer2::Cisco - SNMP Interface to L2 Cisco devices that are
not covered in other classes and the base L2 Cisco class for other device
specific L2 Cisco classes.

=head1 AUTHOR

Max Baker

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $cisco = new SNMP::Info(
                        AutoSpecify => 1,
                        Debug       => 1,
                        # These arguments are passed directly to SNMP::Session
                        DestHost    => 'myswitch',
                        Community   => 'public',
                        Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $cisco->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for Generic Layer 2 Cisco devices and the base L2 Cisco class for
other device specific L2 Cisco classes.

=head2 Inherited Classes

=over

=item SNMP::Info::CiscoVTP

=item SNMP::Info::CDP

=item SNMP::Info::CiscoStats

=item SNMP::Info::CiscoRTT

=item SNMP::Info::CiscoConfig

=item SNMP::Info::CiscoPortSecurity

=item SNMP::Info::CiscoStpExtensions

=item SNMP::Info::CiscoAgg

=item SNMP::Info::Layer2

=back

=head2 Required MIBs

=over

=item Inherited Classes' MIBs

See L<SNMP::Info::CiscoVTP/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CDP/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoStats/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoRTT/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoConfig/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoPortSecurity/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoStpExtensions/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoAgg/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::Layer2/"Required MIBs"> for its own MIB requirements.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $cisco->vendor()

Returns 'cisco'

=back

=head2 Global Methods imported from SNMP::Info::CiscoVTP

See documentation in L<SNMP::Info::CiscoVTP/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CDP

See documentation in L<SNMP::Info::CDP/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CiscoStats

See documentation in L<SNMP::Info::CiscoStats/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CiscoRTT

See documentation in L<SNMP::Info::CiscoRTT/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CiscoConfig

See documentation in L<SNMP::Info::CiscoConfig/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CiscoPortSecurity

See documentation in L<SNMP::Info::CiscoPortSecurity/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CiscoStpExtensions

See documentation in L<SNMP::Info::CiscoStpExtensions/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::Layer2

See documentation in L<SNMP::Info::Layer2/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Table Methods imported from SNMP::Info::CiscoVTP

See documentation in L<SNMP::Info::CiscoVTP/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CDP

See documentation in L<SNMP::Info::CDP/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoStats

See documentation in L<SNMP::Info::CiscoStats/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoRTT

See documentation in L<SNMP::Info::CiscoRTT/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoConfig

See documentation in L<SNMP::Info::CiscoConfig/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoPortSecurity

See documentation in L<SNMP::Info::CiscoPortSecurity/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoStpExtensions

See documentation in L<SNMP::Info::CiscoStpExtensions/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoAgg

See documentation in L<SNMP::Info::CiscoAgg/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::Layer2

See documentation in L<SNMP::Info::Layer2/"TABLE METHODS"> for details.

=cut
