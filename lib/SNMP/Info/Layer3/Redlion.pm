# SNMP::Info::Layer3::Redlion - Red Lion网络设备SNMP接口模块
# 本模块提供对Red Lion网络设备的SNMP信息获取功能
# 支持Red Lion交换机和路由器的网络管理

package SNMP::Info::Layer3::Redlion;

# 版权信息
# Copyright (c) 2019 nick nauwelaerts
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

use strict;
use warnings;

use Exporter;

# 导入Red Lion相关的功能模块
use SNMP::Info::Layer3;    # 基础三层功能

# 定义继承关系，继承基础三层功能
@SNMP::Info::Layer3::Redlion::ISA = qw/
    SNMP::Info::Layer3
    Exporter
    /;
@SNMP::Info::Layer3::Redlion::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并基础三层MIB和Red Lion专用MIB
%MIBS
    = ( %SNMP::Info::Layer3::MIBS, 'RED-LION-RAM-MIB' => 'unitDescription', )
    ;    # Red Lion RAM MIB

# 定义全局变量，合并基础三层全局变量和Red Lion专用全局变量
%GLOBALS = (
    %SNMP::Info::Layer3::GLOBALS,
    'sn_model'  => 'unitDescription',        # Red Lion设备型号
    'sn_os_ver' => 'unitFirmwareVersion',    # Red Lion固件版本
    'sn_serial' => 'unitSerialNumber',       # Red Lion序列号
);

# 定义函数映射，合并基础三层函数
%FUNCS = ( %SNMP::Info::Layer3::FUNCS, );

# 定义数据转换函数，合并基础三层转换函数
%MUNGE = ( %SNMP::Info::Layer3::MUNGE, );

# 获取Red Lion设备的网络层信息
# 返回固定的网络层标识（00000110表示支持二层和三层功能）
sub layers {
    return '00000110';
}

# 获取Red Lion设备的厂商信息
# 返回固定的Red Lion厂商标识
sub vendor {
    return 'redlion';
}

# 获取Red Lion设备的操作系统版本
# 从Red Lion固件版本中获取版本信息
sub os_ver {
    my $redlion = shift;

    return $redlion->sn_os_ver();
}

sub model {
    my $redlion = shift;

    return $redlion->sn_model();
}

sub serial {
    my $redlion = shift;

    return $redlion->sn_serial();
}

# is actually just an embedded linux
# 'sn' refers to "sixnet", the original creators of the device
# layer2::sixnet is for redlion's switch offerings.
# (they also have a different enterprise oid)
sub os {
    return 'sn';
}

1;

__END__

=head1 NAME

SNMP::Info::Layer3::Redlion - SNMP Interface to redlion routers

=head1 AUTHORS

nick nauwelaerts

=head1 SYNOPSIS

    # Let SNMP::Info determine the correct subclass for you.
    my $redlion = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myrouter',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

    my $class      = $redlion->class();
    print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for redlion routers.

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=back

=head2 Required MIBs

=over

=item F<RED-LION-RAM-MIB>

=back

=head2 Inherited MIBs

See L<SNMP::Info::Layer3/"Required MIBs"> for its MIB requirements.

=head1 GLOBALS

These are methods that return scalar value from SNMP.

=over

=item $redlion->layers()

Returns '00000110' since sysServices returns undef.

=item $redlion->model()

Returns the model extracted from C<unitDescription>.

=item $redlion->os()

Returns 'sn'.

=item $redlion->os_ver()

Returns the os version extracted from C<unitFirmwareVersion>.

=item $redlion->serial()

Returns the serial extracted from C<unitSerialNumber>. Must be enabled
in the snmp setup of the device to show this.

=item $redlion->vendor()

Returns 'redlion'.

=back

=head2 Global Methods imported from SNMP::Info::Layer3

See L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head1 TABLE ENTRIES

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Table Methods imported from SNMP::Info::Layer3

See L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=cut
