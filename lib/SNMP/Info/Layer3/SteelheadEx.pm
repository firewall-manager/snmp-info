# SNMP::Info::Layer3::SteelheadEx - Steel Head Ex网络设备SNMP接口模块
# 本模块提供对Steel Head Ex网络设备的SNMP信息获取功能
# 支持Steel Head Ex交换机和路由器的网络管理

# 版权信息
# Copyright (c) 2013 Eric Miller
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

package SNMP::Info::Layer3::SteelheadEx;

use strict;
use warnings;
use Exporter;

# 导入Steel Head Ex相关的功能模块
use SNMP::Info::Layer3;    # 基础三层功能

# 定义继承关系，继承基础三层功能
@SNMP::Info::Layer3::SteelheadEx::ISA       = qw/SNMP::Info::Layer3 Exporter/;
@SNMP::Info::Layer3::SteelheadEx::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %FUNCS, %MIBS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并基础三层MIB和Steel Head Ex专用MIB
%MIBS = ( %SNMP::Info::Layer3::MIBS, 'STEELHEAD-EX-MIB' => 'serialNumber', )
    ;                      # Steel Head Ex MIB

# 定义全局变量，合并基础三层全局变量和Steel Head Ex专用全局变量
%GLOBALS = (
    %SNMP::Info::Layer3::GLOBALS,

    # 完全限定以避免'model'的歧义
    'rb_model' => 'STEELHEAD-EX-MIB::model',    # Steel Head Ex型号
);

# 定义函数映射，合并基础三层函数
%FUNCS = ( %SNMP::Info::Layer3::FUNCS, );

# 定义数据转换函数，合并基础三层转换函数
%MUNGE = ( %SNMP::Info::Layer3::MUNGE, );

# 获取Steel Head Ex设备的网络层信息
# 返回固定的网络层标识（01001100表示支持二层、三层和七层功能）
sub layers {
    return '01001100';
}

# 获取Steel Head Ex设备的厂商信息
# 返回固定的Riverbed厂商标识
sub vendor {
    return 'riverbed';
}

# 获取Steel Head Ex设备的型号信息
# 从Steel Head Ex型号中提取型号名称
sub model {
    my $riverbed = shift;

    # 获取Steel Head Ex型号信息
    my $model = $riverbed->rb_model() || '';

    # 从型号中提取数字部分
    if ( $model =~ /^(\d+)/ ) {
        return $1;
    }
    return $model;
}

sub os {
    return 'steelhead-ex';
}

sub os_ver {
    my $riverbed = shift;

    my $ver = $riverbed->systemVersion() || '';

    if ( $ver =~ /(\d+[\.\d]+)/ ) {
        return $1;
    }

    return $ver;
}

sub serial {
    my $riverbed = shift;

    return $riverbed->serialNumber();
}

1;
__END__

=head1 NAME

SNMP::Info::Layer3::SteelheadEx - SNMP Interface to Riverbed Steelhead WAN
optimization appliances.

=head1 AUTHOR

Eric Miller

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $riverbed = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class = $riverbed->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Abstraction subclass for Riverbed Steelhead WAN optimization appliances.


=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=back

=head2 Required MIBs

F<STEELHEAD-MIB>

=over

=item Inherited Classes' MIBs

See L<SNMP::Info::Layer3/"Required MIBs"> for its own MIB requirements.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $riverbed->vendor()

Returns 'riverbed'

=item $riverbed->model()

Returns the chassis model.

(C<STEELHEAD-MIB::model>)

=item $riverbed->os()

Returns 'steelhead'

=item $riverbed->os_ver()

Returns the software version extracted from (C<systemVersion>).

=item $riverbed->serial()

Returns the chassis serial number.

(C<serialNumber>)

=back

=head2 Overrides

=over

=item $riverbed->layers()

Returns 01001100.  Steelhead does not support bridge MIB, so override reported
layers.

=back

=head2 Globals imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=cut
