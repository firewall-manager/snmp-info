# SNMP::Info::Layer1 - 第一层设备的SNMP接口
#
# Copyright (c) 2008 Max Baker changes from version 0.8 and beyond.
#
# Copyright (c) 2002,2003 Regents of the University of California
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

package SNMP::Info::Layer1;

use strict;
use warnings;
use Exporter;
use SNMP::Info;

@SNMP::Info::Layer1::ISA       = qw/SNMP::Info Exporter/;
@SNMP::Info::Layer1::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %PORTSTAT, %MUNGE );

$VERSION = '3.974000';

# MIB模块定义 - 包含基础MIB和第一层特定MIB
%MIBS = ( %SNMP::Info::MIBS, 'SNMP-REPEATER-MIB' => 'rptrPortGroupIndex' );

# 全局变量定义 - 第一层设备的全局SNMP对象
%GLOBALS = (
    %SNMP::Info::GLOBALS,
    'ports_managed' => 'ifNumber',             # 管理的端口数量
    'rptr_slots'    => 'rptrGroupCapacity',    # 中继器组容量
    'slots'         => 'rptrGroupCapacity',    # 插槽数量
);

# 函数映射定义 - 第一层设备的表函数
%FUNCS = (
    %SNMP::Info::FUNCS,
    'rptr_ports'    => 'rptrGroupPortCapacity',             # 中继器组端口容量
    'rptr_port'     => 'rptrPortIndex',                     # 中继器端口索引
    'rptr_slot'     => 'rptrPortGroupIndex',                # 中继器端口组索引
    'rptr_up_admin' => 'rptrPortAdminStatus',               # 中继器端口管理状态
    'rptr_up'       => 'rptrPortOperStatus',                # 中继器端口操作状态
    'rptr_last_src' => 'rptrAddrTrackNewLastSrcAddress',    # 中继器地址跟踪最后源地址
);

# 数据格式化定义 - 第一层设备的数据格式化函数
%MUNGE = (

    # 继承所有内置的格式化函数
    %SNMP::Info::MUNGE,
    'rptr_last_src' => \&SNMP::Info::munge_mac,    # 中继器最后源地址使用MAC地址格式化
);

# 方法重写

# 端口数量方法 - 假设管理的端口不在中继器端口中？
sub ports {

    # 获取第一层设备的总端口数量
    my $l1 = shift;

    my $ports      = $l1->ports_managed();    # 获取管理的端口数量
    my $rptr_ports = $l1->rptr_ports();       # 获取中继器端口信息

    # 累加所有中继器组的端口数量
    foreach my $group ( keys %$rptr_ports ) {
        $ports += $rptr_ports->{$group};
    }

    return $ports;
}

# 设备型号方法 - 查看sysObjectID，它给出包含在专有MIB中的系统名称的OID
sub model {

    # 获取第一层设备的型号信息
    my $l1    = shift;
    my $id    = $l1->id();                   # 获取系统对象ID
    my $model = &SNMP::translateObj($id);    # 翻译OID为对象名称

    # HP设备型号处理
    $model =~ s/^hpswitch//i;

    # Cisco设备型号处理
    $model =~ s/sysid$//i;

    return $model;
}

sub vendor {

    # 设备厂商识别方法 - 通过系统描述信息识别设备厂商
    my $l1    = shift;                 # Layer1对象
    my $descr = $l1->description();    # 获取系统描述信息

    # 通过系统描述中的关键词识别厂商
    return 'hp' if ( $descr =~ /hp/i );    # HP设备
    return 'cisco'
        if ( $descr =~ /(catalyst|cisco|ios)/i );    # Cisco设备（包括Catalyst、IOS）
    return 'allied' if ( $descr =~ /allied/i );      # Allied设备
    return 'asante' if ( $descr =~ /asante/i );      # Asante设备

    return 'unknown';                                # 未知厂商
}

# 接口信息获取方法 - 默认使用描述字段
sub interfaces {

    # 获取第一层设备的接口信息
    my $l1      = shift;                             # Layer1对象
    my $partial = shift;                             # 部分查询标志

    # 获取标准接口索引和中继器端口信息
    my $interfaces = $l1->i_index($partial)   || {};    # 标准接口索引
    my $rptr_port  = $l1->rptr_port($partial) || {};    # 中继器端口信息

    # 将中继器端口添加到接口列表中
    foreach my $port ( keys %$rptr_port ) {
        $interfaces->{$port} = $port;
    }
    return $interfaces;
}

sub i_up_admin {

    # 接口管理状态获取方法 - 获取接口的管理启用/禁用状态
    my $l1      = shift;                                # Layer1对象
    my $partial = shift;                                # 部分查询标志

    # 获取标准接口管理状态和中继器端口管理状态
    my $i_up_admin    = $l1->SUPER::i_up_admin($partial) || {};    # 标准接口管理状态
    my $rptr_up_admin = $l1->rptr_up_admin($partial)     || {};    # 中继器端口管理状态

    # 处理中继器端口的管理状态
    foreach my $key ( keys %$rptr_up_admin ) {
        my $up = $rptr_up_admin->{$key};

        # 将中继器状态转换为标准状态
        $i_up_admin->{$key} = 'up'   if $up =~ /enabled/;     # 启用状态
        $i_up_admin->{$key} = 'down' if $up =~ /disabled/;    # 禁用状态
    }

    return $i_up_admin;
}

sub i_up {

    # 接口运行状态获取方法 - 获取接口的实际运行状态
    my $l1      = shift;    # Layer1对象
    my $partial = shift;    # 部分查询标志

    # 获取标准接口运行状态和中继器端口运行状态
    my $i_up    = $l1->SUPER::i_up($partial) || {};    # 标准接口运行状态
    my $rptr_up = $l1->rptr_up($partial)     || {};    # 中继器端口运行状态

    # 处理中继器端口的运行状态
    foreach my $key ( keys %$rptr_up ) {
        my $up = $rptr_up->{$key};

        # 只有操作状态的端口才标记为up
        $i_up->{$key} = 'up' if $up =~ /operational/;
    }

    return $i_up;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer1 - SNMP Interface to network devices serving Layer1 only.

=head1 AUTHOR

Max Baker

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $l1 = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class = $l1->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

 # Let's get some basic Port information
 my $interfaces = $l1->interfaces();
 my $i_up       = $l1->i_up();
 my $i_speed    = $l1->i_speed();

 foreach my $iid (keys %$interfaces) {
    my $port  = $interfaces->{$iid};
    my $up    = $i_up->{$iid};
    my $speed = $i_speed->{$iid}
    print "Port $port is $up. Port runs at $speed.\n";
 }

=head1 DESCRIPTION

This class is usually used as a superclass for more specific device classes
listed under SNMP::Info::Layer1::*   Please read all docs under SNMP::Info
first.

Provides abstraction to the configuration information obtainable from a
Layer1 device through SNMP.  Information is stored in a number of MIBs.

For speed or debugging purposes you can call the subclass directly, but not
after determining a more specific class using the method above.

 my $l1 = new SNMP::Info::Layer1(...);

=head2 Inherited Classes

=over

=item SNMP::Info

=back

=head2 Required MIBs

=over

=item F<SNMP-REPEATER-MIB>

=back

MIBs required for L<SNMP::Info/"REQUIREMENTS">

See L<SNMP::Info/"REQUIREMENTS"> for its MIB requirements.

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $l1->ports_managed()

Gets the number of ports under the interface mib

(C<ifNumber>)

=back

=head2 Overrides

=over

=item $l1->model()

Cross references $l1->id() with product IDs.

For HP devices, removes C<'hpswitch'> from the name

For Cisco devices, removes C<'sysid'> from the name

=item $l1->vendor()

Tries to discover the vendor from $l1->model() and $l1->vendor()

=item $l1->ports()

Adds the values from rptr_ports() and ports_managed()

=item $l1->slots()

Number of 'groups' in the Repeater MIB

(C<rptrGroupCapacity>)

=back

=head2 Global Methods imported from SNMP::Info

See documentation in L<SNMP::Info/"USAGE"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Overrides

=over

=item $l1->interfaces()

Returns reference to the map between IID and physical Port.

=item $l1->i_up()

Returns reference to map of IIDs to link status.

=item $l1->i_up_admin()

Returns reference to map of IIDs to administrative link status.

=back

=head2 Repeater MIB

=over

=item $l1->rptr_ports()

Number of ports in each group.

(C<rptrGroupPortCapacity>)

=item $l1->rptr_port()

Port number in Group

(C<rptrPortIndex>)

=item $l1->rptr_slot()

Group (slot) Number for given port.

(C<rptrPortGroupIndex>)

=item $l1->rptr_up_admin()

(C<rptrPortAdminStatus>)

=item $l1->rptr_up()

(C<rptrPortOperStatus>)

=item $l1->rptr_last_src()

(C<rptrAddrTrackNewLastSrcAddress>)

=back

=head2 Table Methods imported from SNMP::Info

See documentation in L<SNMP::Info/"USAGE"> for details.

=cut
