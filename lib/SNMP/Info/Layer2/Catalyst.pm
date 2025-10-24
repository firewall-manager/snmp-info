# SNMP::Info::Layer2::Catalyst - Cisco Catalyst设备SNMP接口模块
# 本模块提供对运行Catalyst OS的Cisco Catalyst系列交换机的SNMP信息获取功能
# 支持Cisco Catalyst 2920、4000、5000、6000（混合模式）系列交换机的网络管理

# 版权信息
# Copyright (c) 2002,2003 Regents of the University of California
# Copyright (c) 2008 Max Baker changes from version 0.8 and beyond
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

package SNMP::Info::Layer2::Catalyst;

use strict;
use warnings;
use Exporter;

# 导入Catalyst相关的功能模块
use SNMP::Info::CiscoStack;       # Cisco堆栈功能
use SNMP::Info::Layer2::Cisco;    # Cisco二层功能

# 定义继承关系，继承Cisco堆栈和Cisco二层功能
@SNMP::Info::Layer2::Catalyst::ISA
    = qw/SNMP::Info::CiscoStack SNMP::Info::Layer2::Cisco Exporter/;
@SNMP::Info::Layer2::Catalyst::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并Cisco二层和Cisco堆栈MIB
%MIBS = (
    %SNMP::Info::Layer2::Cisco::MIBS,    # Cisco二层MIB
    %SNMP::Info::CiscoStack::MIBS,       # Cisco堆栈MIB
);

# 定义全局变量，合并Cisco二层和Cisco堆栈全局变量
%GLOBALS = (
    %SNMP::Info::Layer2::Cisco::GLOBALS,    # Cisco二层全局变量
    %SNMP::Info::CiscoStack::GLOBALS,       # Cisco堆栈全局变量
);

# 定义函数映射，合并Cisco二层和Cisco堆栈函数
%FUNCS = (
    %SNMP::Info::Layer2::Cisco::FUNCS,      # Cisco二层函数
    %SNMP::Info::CiscoStack::FUNCS,         # Cisco堆栈函数
);

# 定义数据转换函数，合并Cisco二层和Cisco堆栈转换函数
%MUNGE = (
    %SNMP::Info::Layer2::Cisco::MUNGE,      # Cisco二层转换函数
    %SNMP::Info::CiscoStack::MUNGE,         # Cisco堆栈转换函数
);

# 重写的方法

# 获取Catalyst设备的物理接口信息
# 如果接口ID是物理端口，则将哈希条目设置为true
sub i_physical {
    my $cat = shift;

    # 获取端口到接口ID的映射
    my $p_port = $cat->p_port() || {};

    my %i_physical;

    # 遍历所有端口
    foreach my $port ( keys %$p_port ) {
        my $iid = $p_port->{$port};

        # 标记为物理接口
        $i_physical{$iid} = 1;
    }
    return \%i_physical;
}

# 获取Catalyst设备的厂商信息
# 返回固定的Cisco厂商标识
sub vendor {
    return 'cisco';
}

# 获取Catalyst设备的操作系统信息
# 返回固定的Catalyst操作系统标识
sub os {
    return 'catalyst';
}

# 获取Catalyst设备的操作系统版本信息
# 尝试使用父类的os_ver方法，如果失败则使用模块软件版本
sub os_ver {
    my $cat = shift;

    # 尝试使用父类的操作系统版本方法
    my $os_ver = $cat->SUPER::os_ver();
    return $os_ver if defined $os_ver;

    # 获取模块软件版本信息
    my $m_swver = $cat->m_swver();
    return unless defined $m_swver;

    # 假设.1条目是机箱和我们想要的软件版本
    return $m_swver->{1} if defined $m_swver->{1};
    return;
}

# 获取Catalyst设备的桥接端口索引信息
# 针对不完整的bp_index的解决方案
sub bp_index {
    my $cat = shift;

    # 获取端口索引信息
    my $p_index = $cat->p_port() || {};

    # 获取端口对象索引信息
    my $b_index = $cat->p_oidx() || {};

    my %bp_index;

    # 遍历所有端口索引
    foreach my $iid ( keys %$p_index ) {
        my $ifidx = $p_index->{$iid};
        next unless defined $ifidx;

        # 获取桥接端口索引，默认为0
        my $bpidx = $b_index->{$iid} || 0;
        $bp_index{$bpidx} = $ifidx;
    }
    return \%bp_index;
}

# 获取Catalyst设备的Cisco通用索引信息
# 返回1，表示使用VLAN索引
sub cisco_comm_indexing {
    return 1;
}

# 获取Catalyst设备的接口信息
# 返回SNMP接口标识符（iid）和物理端口名称之间的映射
sub interfaces {
    my $cat     = shift;
    my $partial = shift;

    # 获取接口索引信息
    my $i_index = $cat->i_index($partial);

    # 获取端口名称信息
    my $portnames = $cat->p_port() || {};

    # 反转端口名称映射
    my %portmap = reverse %$portnames;

    my %interfaces = ();

    # 遍历所有接口索引
    foreach my $iid ( keys %$i_index ) {
        next unless defined $iid;

        # 获取接口信息并替换点为斜杠
        my $if = $i_index->{$iid};
        $if =~ s/\./\// if $if;

        # 获取端口信息并替换点为斜杠
        my $port = $portmap{$iid};
        $port =~ s/\./\// if $port;

        # 使用端口名称或接口信息
        $interfaces{$iid} = $port || $if;
    }
    return \%interfaces;
}

# 获取Catalyst设备的接口名称信息
# 返回接口ID到人工设置名称的哈希引用
sub i_name {
    my $cat     = shift;
    my $partial = shift;

    # 获取端口到接口ID的映射
    my $p_port = $cat->p_port() || {};

    # 获取端口名称信息
    my $p_name = $cat->p_name() || {};

    my %i_name;

    # 遍历所有端口名称
    foreach my $port ( keys %$p_name ) {
        my $iid = $p_port->{$port};
        next unless defined $iid;

        # 如果指定了partial参数，进行匹配过滤
        next if ( defined $partial and $iid !~ /^$partial$/ );

        # 设置接口名称
        $i_name{$iid} = $p_name->{$port};
    }
    return \%i_name;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer2::Catalyst - SNMP Interface to Cisco Catalyst devices
running Catalyst OS.

=head1 AUTHOR

Max Baker

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $cat = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $cat->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

SNMP::Info subclass to provide information for Cisco Catalyst series switches
running CatOS.

This class includes the Catalyst 2920, 4000, 5000, 6000 (hybrid mode)
families.

This subclass is not for all devices that have the name Catalyst.  Note that
some Catalyst switches run IOS, like the 2900 and 3550 families.  Cisco
Catalyst 1900 switches use their own MIB and have a separate subclass.  Use
the method above to have SNMP::Info determine the appropriate subclass before
using this class directly.

See SNMP::Info::device_type() for specifics.

Note:  Some older Catalyst switches will only talk SNMP version 1.  Some
newer ones will not return all their data if connected via Version 1.

For speed or debugging purposes you can call the subclass directly, but not
after determining a more specific class using the method above.

 my $cat = new SNMP::Info::Layer2::Catalyst(...);

=head2 Inherited Classes

=over

=item SNMP::Info::Layer2::Cisco

=item SNMP::Info::CiscoStack

=back

=head2 Required MIBs

=over

=item Inherited Classes' MIBs

See L<SNMP::Info::Layer2::Cisco/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoStack/"Required MIBs"> for its own MIB requirements.

=back

These MIBs are found in the standard v2 MIBs from Cisco.

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $cat->os()

Returns 'catalyst'

=item $cat->os_ver()

Tries to use the value from SNMP::Info::CiscoStats->os_ver() and if it fails
it grabs $cat->m_swver()->{1} and uses that.

=item $cat->vendor()

Returns 'cisco'

=item $cat->cisco_comm_indexing()

Returns 1.  Use vlan indexing.

=back

=head2 Global Methods imported from SNMP::Info::Layer2::Cisco

See documentation in L<SNMP::Info::Layer2::Cisco/"GLOBALS"> for details.

=head2 Global Methods imported from SNMP::Info::CiscoStack

See documentation in L<SNMP::Info::CiscoStack/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Overrides

=over

=item $cat->interfaces()

Returns the map between SNMP Interface Identifier (iid) and physical port
name.

=item $cat->i_name()

Returns reference to hash of iid to human set name.

C<portName>

=item $cat->i_physical()

Returns a map to IID for ports that are physical ports, not vlans, etc.

=item $cat->bp_index()

Returns reference to hash of bridge port table entries map back to interface
identifier (iid)

Crosses (C<portCrossIndex>) to (C<portIfIndex>) since some devices seem to
have problems with F<BRIDGE-MIB>

=back

=head2 Table Methods imported from SNMP::Info::Layer2::Cisco

See documentation in L<SNMP::Info::Layer2::Cisco/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoStack

See documentation in L<SNMP::Info::CiscoStack/"TABLE METHODS"> for details.

=cut
