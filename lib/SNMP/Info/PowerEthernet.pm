# SNMP::Info::PowerEthernet
#
# Copyright (c) 2008 Bill Fenner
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

package SNMP::Info::PowerEthernet;

# 以太网供电模块 - 提供对POWER-ETHERNET-MIB的SNMP接口
# 用于获取PoE（IEEE 802.3af）设备的供电信息和状态

use strict;
use warnings;
use Exporter;
use SNMP::Info;

@SNMP::Info::PowerEthernet::ISA       = qw/SNMP::Info Exporter/;
@SNMP::Info::PowerEthernet::EXPORT_OK = qw//;

our ( $VERSION, %MIBS, %FUNCS, %GLOBALS, %MUNGE );

$VERSION = '3.974000';

# MIB文件定义 - 使用POWER-ETHERNET-MIB获取PoE端口检测状态
%MIBS = ( 'POWER-ETHERNET-MIB' => 'pethPsePortDetectionStatus' );

# 全局变量映射 - PoE模块没有全局变量
%GLOBALS = ();

# 函数映射表 - 定义PoE相关方法到SNMP MIB对象的映射
%FUNCS = (

    # pethPsePortTable部分
    'peth_port_admin'  => 'pethPsePortAdminEnable',             # PoE端口管理状态
    'peth_port_status' => 'pethPsePortDetectionStatus',         # PoE端口检测状态
    'peth_port_class'  => 'pethPsePortPowerClassifications',    # PoE端口功率分类

    # pethMainPseTable部分
    'peth_power_watts'       => 'pethMainPsePower',               # 电源容量（瓦特）
    'peth_power_status'      => 'pethMainPseOperStatus',          # 电源运行状态
    'peth_power_consumption' => 'pethMainPseConsumptionPower',    # 电源消耗功率
    'peth_power_threshold'   => 'pethMainPseUsageThreshold',      # 电源使用阈值
);

# 数据格式化映射 - PoE模块没有特殊格式化需求
%MUNGE = ();

# POWER-ETHERNET-MIB没有定义其"模块"/"端口"索引到ifIndex的映射
# 不同厂商以不同方式实现。这是一个较差的回退方案：
# 如果所有模块值=1，返回端口号，假设端口号=ifindex
# 如果有模块!=1，这种启发式方法不起作用，所以返回undef
sub peth_port_ifindex {

    # PoE端口接口索引映射方法 - 将PoE端口索引映射到接口索引
    # 这是一个启发式方法，假设模块号=1时端口号等于接口索引
    my $peth    = shift;
    my $partial = shift;

    # 获取PoE端口状态信息
    my $peth_port_status  = $peth->peth_port_status($partial);
    my $peth_port_ifindex = {};

    # 遍历端口状态，建立映射关系
    foreach my $i ( keys %$peth_port_status ) {
        my ( $module, $port ) = split( /\./, $i );
        if ( $module != 1 ) {

            # 这种启发式方法不起作用，所以返回空
            # 如果你有这种情况，必须编写设备特定版本的这个函数
            return;
        }
        $peth_port_ifindex->{$i} = $port;
    }
    return $peth_port_ifindex;
}

# 鼓励子类重写此方法以报告与设备实际协商的内容
# 如果使用了具有更多值的协议（例如CDP）
sub peth_port_neg_power {

    # PoE端口协商功率方法 - 计算端口协商的功率值（毫瓦）
    # 基于802.3af功率分类标准计算最大功率
    my $peth    = shift;
    my $partial = shift;

    # 获取PoE端口状态和功率分类信息
    my $peth_port_status = $peth->peth_port_status($partial);
    my $peth_port_class  = $peth->peth_port_class($partial);

    # 802.3af功率分类的最大功率值（毫瓦）
    my $poemax = {
        'class0' => 12950,    # 0级：最大12.95W
        'class1' => 3840,     # 1级：最大3.84W
        'class2' => 6490,     # 2级：最大6.49W
        'class3' => 12950,    # 3级：最大12.95W
        'class4' => 25500     # 4级：最大25.5W
    };

    my $peth_port_neg_power = {};

    # 遍历端口状态，计算协商功率
    foreach my $i ( keys %$peth_port_status ) {
        if ( $peth_port_status->{$i} eq 'deliveringPower' ) {
            $peth_port_neg_power->{$i} = $poemax->{ $peth_port_class->{$i} };
        }
    }
    return $peth_port_neg_power;
}

1;

__END__

=head1 NAME

SNMP::Info::PowerEthernet - SNMP Interface to data stored in
F<POWER-ETHERNET-MIB>.

=head1 AUTHOR

Bill Fenner

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $poe = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $poe->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

F<POWER-ETHERNET-MIB> is used to describe PoE (IEEE 802.3af)

Create or use a device subclass that inherit this class.  Do not use directly.

For debugging purposes you can call this class directly as you would
SNMP::Info

 my $poe = new SNMP::Info::PowerEthernet (...);

=head2 Inherited Classes

none.

=head2 Required MIBs

=over

=item F<POWER-ETHERNET-MIB>

=back

=head1 GLOBALS

none.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Power Port Table

Selected values from the C<pethPsePortTable>

=over

=item $poe->peth_port_admin()

Administrative status: is this port permitted to deliver power?

C<pethPsePortAdminEnable>

=item $poe->peth_port_status()

Current status: is this port delivering power, searching, disabled, etc?

C<pethPsePortDetectionStatus>

=item $poe->peth_port_class()

Device class: if status is delivering power, this represents the 802.3af
class of the device being powered.

C<pethPsePortPowerClassifications>

=item $poe->peth_port_ifindex()

A mapping function from the C<pethPsePortTable> INDEX of
module.port to an C<ifIndex>.  The default mapping ignores the
module (returning undef if there are any module values greater
than 1) and returns the port number, assuming that there is a
1:1 mapping.

This mapping is more or less left up to the device vendor to
implement; the MIB gives only very weak guidance.
A given device class may implement its own version
of this function (e.g., see Info::CiscoPower).

=item $poe->peth_port_neg_power()

The power, in milliwatts, that has been committed to this port.
This value is derived from the 802.3af class of the device being
powered, but may be overridden by a subclass that has information
from another source (e.g., if a different protocol, such as CDP,
was used to negotiate the power level.)

=back

=head2 Power Supply Table

=over

=item $poe->peth_power_watts()

The power supply's capacity, in watts.

C<pethMainPsePower>

=item $poe->peth_power_status()

The power supply's operational status.

C<pethMainPseOperStatus>

=item $poe->peth_power_consumption()

How much power, in watts, this power supply has been committed to
deliver.  (Note: certain devices seem to supply this value in milliwatts,
so be cautious interpreting it.)

C<pethMainPseConsumptionPower>

=item $poe->peth_power_threshold()

The threshold (in percent) of consumption required to raise an
alarm.

C<pethMainPseUsageThreshold>

=back

=cut
