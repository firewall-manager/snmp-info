# SNMP::Info::Layer3::PaloAlto - Palo Alto防火墙设备SNMP接口模块
#
# 本模块提供对Palo Alto防火墙设备的SNMP信息获取功能
# 支持PA系列下一代防火墙和网络安全设备的网络管理
#
# Copyright (c) 2014-2016 Max Kosmach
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

package SNMP::Info::Layer3::PaloAlto;

use strict;
use warnings;
use Exporter;

# 导入基础三层功能模块
use SNMP::Info::Layer3;

# 定义继承关系，继承基础三层功能和导出器
@SNMP::Info::Layer3::PaloAlto::ISA       = qw/SNMP::Info::Layer3 Exporter/;
@SNMP::Info::Layer3::PaloAlto::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并二层、三层和Palo Alto专用MIB
%MIBS = (
    %SNMP::Info::Layer2::MIBS,                        # 基础二层MIB
    %SNMP::Info::Layer3::MIBS,                        # 基础三层MIB
    'PAN-COMMON-MIB'   => 'panSysSwVersion',          # Palo Alto通用MIB
    'PAN-PRODUCTS-MIB' => 'panProductsMibsModule',    # Palo Alto产品MIB
);

# 定义全局变量映射，合并二层、三层和Palo Alto专用变量
%GLOBALS = (
    %SNMP::Info::Layer2::GLOBALS,                     # 基础二层全局变量
    %SNMP::Info::Layer3::GLOBALS,                     # 基础三层全局变量
    'mac' => 'ifPhysAddress.1',                       # 接口1的物理地址作为设备MAC

    # 来自PAN-COMMON-MIB的OID
    'os_ver'   => 'panSysSwVersion',                  # Palo Alto软件版本
    'serial1'  => 'panSysSerialNumber',               # 设备序列号
    'pa_model' => 'panChassisType',                   # Palo Alto机箱类型
);

# 定义函数映射，合并二层和三层函数
%FUNCS = (
    %SNMP::Info::Layer2::FUNCS,                       # 基础二层函数
    %SNMP::Info::Layer3::FUNCS,                       # 基础三层函数
);

# 定义数据转换函数映射，合并二层和三层转换函数
%MUNGE = (
    %SNMP::Info::Layer2::MUNGE,                       # 基础二层数据转换
    %SNMP::Info::Layer3::MUNGE,                       # 基础三层数据转换
);

# 获取Palo Alto设备的厂商信息
# 返回固定的Palo Alto Networks厂商标识
sub vendor {
    return 'palo alto networks';
}

# 获取Palo Alto设备的型号信息
# 从机箱类型中提取并清理型号名称
sub model {
    my $pa = shift;

    # 获取机箱类型信息
    # pa_model: Palo Alto机箱类型标识
    my $model = $pa->pa_model;

    # 清理型号名称，移除PAN前缀
    # 例如：panPA-500 -> PA-500
    $model =~ s/^pan//;

    # 返回清理后的型号名称
    return $model;
}

# 获取Palo Alto设备的操作系统信息
# 返回固定的PAN-OS操作系统标识
sub os {
    return 'PAN-OS';
}

# 获取设备支持的网络层信息
# 返回Palo Alto设备支持的网络层标识
# 01001100表示支持L1(物理层)、L3(网络层)、L4(传输层)、L7(应用层)
sub layers {
    return '01001100';
}

# 待办事项：
# 支持来自ENTITY-SENSOR-MIB的风扇和温度传感器
# 测试其他Palo Alto设备

1;
__END__

=head1 NAME

SNMP::Info::Layer3::PaloAlto - SNMP Interface to Palo Alto devices

=head1 AUTHORS

Max Kosmach

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $pa = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myrouter',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $pa->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for Palo Alto devices

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=back

=head2 Required MIBs

=over

=item F<PAN-COMMON-MIB>

=item F<PAN-PRODUCTS-MIB>

=item Inherited Classes' MIBs

See L<SNMP::Info::Layer3> for its own MIB requirements.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $pa->vendor()

Returns C<'palo alto networks'>.

=item $pa->os()

Returns C<'PAN-OS'>.

=item $pa->model()

Returns the value of C<panChassisType.0>.

=item $pa->os_ver()

Returns the value of C<panSysSwVersion.0>.

=item $pa->serial()

Returns the value of C<panSysSerialNumber.0>.

=back

=head2 Overrides

=over

=item $pa->layers()

Returns 01001100. Palo Alto doesn't report layers, modified to reflect
Layer 3,4,7 functionality.

=back

=head2 Globals imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3> for details.

=head1 TABLE ENTRIES

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3> for details.

=cut
