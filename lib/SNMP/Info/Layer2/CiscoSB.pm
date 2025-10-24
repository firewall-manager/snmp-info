# SNMP::Info::Layer2::CiscoSB - Cisco Small Business网络设备SNMP接口模块
# 本模块提供对Cisco Small Business系列网络设备的SNMP信息获取功能
# 支持Cisco Small Business（原LinkSys）管理交换机的网络管理

# 版权信息
# Copyright (c) 2013 Nic Bernstein
#
# Copyright (c) 2008-2009 Max Baker changes from version 0.8 and beyond.
#
# Copyright (c) 2003 Regents of the University of California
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

package SNMP::Info::Layer2::CiscoSB;

use strict;
use warnings;
use Exporter;

# 导入Cisco Small Business相关的功能模块
use SNMP::Info::Layer2;         # 基础二层功能
use SNMP::Info::EtherLike;      # 以太网功能
use SNMP::Info::CiscoStats;     # Cisco统计信息功能
use SNMP::Info::CiscoConfig;    # Cisco配置功能
use SNMP::Info::CDP;            # Cisco CDP（Cisco Discovery Protocol）功能

# 定义继承关系，继承基础二层、以太网、Cisco统计信息、Cisco配置和CDP功能
@SNMP::Info::Layer2::CiscoSB::ISA
    = qw/SNMP::Info::Layer2 SNMP::Info::EtherLike
    SNMP::Info::CiscoStats SNMP::Info::CiscoConfig SNMP::Info::CDP Exporter/;
@SNMP::Info::Layer2::CiscoSB::EXPORT_OK = qw//;

our ( $VERSION, %FUNCS, %GLOBALS, %MIBS, %MUNGE );

$VERSION = '3.974000';

# 定义全局变量，合并基础二层、以太网、Cisco统计信息、Cisco配置、CDP和CiscoSB专用全局变量
%GLOBALS = (
    %SNMP::Info::Layer2::GLOBALS,           # 基础二层全局变量
    %SNMP::Info::EtherLike::GLOBALS,        # 以太网全局变量
    %SNMP::Info::CiscoStats::GLOBALS,       # Cisco统计信息全局变量
    %SNMP::Info::CiscoConfig::GLOBALS,      # Cisco配置全局变量
    %SNMP::Info::CDP::GLOBALS,              # Cisco CDP全局变量
    'descr' => 'sysDescr',                  # CiscoSB系统描述
    'mac'   => 'rndBasePhysicalAddress',    # CiscoSB物理地址
);

# 定义函数映射，合并基础二层、以太网、Cisco统计信息、Cisco配置、CDP和CiscoSB专用函数
%FUNCS = (
    %SNMP::Info::Layer2::FUNCS,                         # 基础二层函数
    %SNMP::Info::EtherLike::FUNCS,                      # 以太网函数
    %SNMP::Info::CiscoStats::FUNCS,                     # Cisco统计信息函数
    %SNMP::Info::CiscoConfig::FUNCS,                    # Cisco配置函数
    %SNMP::Info::CDP::FUNCS,                            # Cisco CDP函数
    'peth_port_power' => 'rlPethPsePortOutputPower',    # CiscoSB PoE端口功率
);

# 定义所需的MIB信息，合并基础二层、以太网、Cisco统计信息、Cisco配置、CDP和CiscoSB专用MIB
%MIBS = (
    %SNMP::Info::Layer2::MIBS,                                # 基础二层MIB
    %SNMP::Info::EtherLike::MIBS,                             # 以太网MIB
    %SNMP::Info::CiscoStats::MIBS,                            # Cisco统计信息MIB
    %SNMP::Info::CiscoConfig::MIBS,                           # Cisco配置MIB
    %SNMP::Info::CDP::MIBS,                                   # Cisco CDP MIB
    'CISCOSB-POE-MIB' => 'rlPethPsePortOutputPower',    # CiscoSB PoE MIB
    'CISCOSB-DEVICEPARAMS-MIB' => 'rndBasePhysicalAddress',   # CiscoSB设备参数MIB
);

# 定义数据转换函数，合并基础二层、以太网、Cisco统计信息、Cisco配置和CDP转换函数
%MUNGE = (
    %SNMP::Info::Layer2::MUNGE,                               # 基础二层转换函数
    %SNMP::Info::EtherLike::MUNGE,                            # 以太网转换函数
    %SNMP::Info::CiscoStats::MUNGE,                           # Cisco统计信息转换函数
    %SNMP::Info::CiscoConfig::MUNGE,                          # Cisco配置转换函数
    %SNMP::Info::CDP::MUNGE,                                  # Cisco CDP转换函数
);

# 获取Cisco Small Business设备的厂商信息
# 返回固定的Cisco厂商标识
sub vendor {
    return 'cisco';
}

# 获取Cisco Small Business设备的操作系统信息
# 返回固定的ROS（Router Operating System）操作系统标识
sub os {
    return 'ros';
}

# 获取Cisco Small Business设备的序列号
# 遍历实体物理序列号表并返回找到的第一个序列号
sub serial {
    my $ciscosb = shift;

    # 获取实体序列号信息
    my $e_serial = $ciscosb->e_serial();

    # 查找此设备的实体表条目
    foreach my $e ( sort keys %$e_serial ) {

        # 如果序列号存在且不为空，返回序列号
        if ( defined $e_serial->{$e} and $e_serial->{$e} !~ /^\s*$/ ) {
            return $e_serial->{$e};
        }
    }
}

# 获取Cisco Small Business设备的操作系统版本
# 从实体物理软件版本表中获取软件版本信息
sub os_ver {
    my $ciscosb = shift;

    # 获取实体软件版本信息
    my $e_swver = $ciscosb->e_swver();

    # 遍历所有实体，查找有效的软件版本
    foreach my $e ( sort keys %$e_swver ) {

        # 如果软件版本存在且不为空，返回软件版本
        if ( defined $e_swver->{$e} and $e_swver->{$e} !~ /^\s*$/ ) {
            return $e_swver->{$e};
        }
    }
}

# 获取Cisco Small Business设备的型号信息
# 从实体物理型号表中获取型号名称，并可选择添加硬件版本信息
sub model {
    my $ciscosb = shift;

    # 获取实体型号信息
    my $e_model = $ciscosb->e_model();

    # 获取实体硬件版本信息（可选）
    my $e_hwver = $ciscosb->e_hwver();

    # 遍历所有实体，查找有效的型号信息
    foreach my $e ( sort keys %$e_model ) {

        # 如果型号存在且不为空，返回型号
        if ( defined $e_model->{$e} and $e_model->{$e} !~ /^\s*$/ ) {
            return $e_model->{$e};

            # 可选：组合型号和硬件版本信息
            #my $model = "$e_model->{$e} $e_hwver->{$e}";
            #return $model;
        }
    }

    # 如果没有找到有效的型号信息，返回系统描述
    return $ciscosb->description();
}

# 获取Cisco Small Business设备的接口双工模式信息
# CISCOSBinterfaces.mib也包含双工信息（如果需要）
sub i_duplex {
    my $ciscosb = shift;
    my $partial = shift;

    # 获取以太网双工模式信息
    my $el_duplex = $ciscosb->el_duplex($partial);

    # 如果双工信息存在且有数据
    if ( defined $el_duplex and scalar( keys %$el_duplex ) ) {
        my %i_duplex;

        # 遍历所有端口，处理双工模式信息
        foreach my $el_port ( keys %$el_duplex ) {
            my $duplex = $el_duplex->{$el_port};
            next unless defined $duplex;

            # 根据双工模式设置接口双工状态
            $i_duplex{$el_port} = 'half' if $duplex =~ /half/i;    # 半双工
            $i_duplex{$el_port} = 'full' if $duplex =~ /full/i;    # 全双工
        }
        return \%i_duplex;
    }
}

# 获取Cisco Small Business设备的接口信息
# ifDescr对于同一类别的所有接口都是相同的，但ifName是唯一的
# 所以使用ifName作为端口名称
sub interfaces {
    my $ciscosb = shift;
    my $partial = shift;

    # 获取接口名称信息
    my $interfaces = $ciscosb->i_name($partial);

    return $interfaces;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer2::CiscoSB - SNMP Interface to Cisco Small Business series

=head1 AUTHOR

Nic Bernstein (shamelessly stolen from Max Baker's Aironet code)

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $ciscosb = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $ciscosb->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Provides interface to SNMP Data available on Cisco Small Business (nee LinkSys)
managed switches. [i.e. those matching enterprises(1).cisco(9).otherEnterprises(6).ciscosb(1)]

=head2 Inherited Classes

=over

=item SNMP::Info::CDP

=item SNMP::Info::CiscoConfig

=item SNMP::Info::CiscoStats

=item SNMP::Info::EtherLike

=item SNMP::Info::Layer2

=back

=head2 Required MIBs

=over

=item F<CISCOSB-DEVICEPARAMS-MIB>

=item F<CISCOSB-POE-MIB>

=item Inherited Classes

MIBs required by the inherited classes listed above.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP.

=over

=item $ciscosb->mac()

Returns mac from (C<rndBasePhysicalAddress>)

=item $ciscosb->os_ver()

Returns software version (C<entPhysicalSoftwareRev>)

=item $ciscosb->serial()

Returns serial number of unit (C<entPhysicalSerialNum>)

=item $ciscosb->model()

Returns model and hardware revision of unit
(C<entPhysicalModelName+entPhysicalHardwareRev>)

=back

=head2 Overrides

=over

=item $ciscosb->vendor()

Returns 'cisco'.

=item $ciscosb->os()

Returns 'ros'.

=back

=head2 Globals imported from SNMP::Info::Layer2

See documentation in L<SNMP::Info::Layer2/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::EtherLike

See documentation in L<SNMP::Info::EtherLike/"GLOBALS"> for details.

=head1 TABLE METHODS

=over

=item $ciscosb->peth_port_power()

Power supplied by PoE ports, in milliwatts.
(C<rlPethPsePortOutputPower>)

=item $ciscosb->i_duplex()

Return duplex based upon the result of EtherLike->el_duplex().

=back

=head2 Overrides

=over

=item $ciscosb->interfaces()

Uses the i_name() field.

=back

=head2 Table Methods imported from SNMP::Info::Layer2

See documentation in L<SNMP::Info::Layer2/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::EtherLike

See documentation in L<SNMP::Info::EtherLike/"TABLE METHODS"> for details.

=cut
