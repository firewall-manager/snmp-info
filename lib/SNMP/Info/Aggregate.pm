# SNMP::Info::Aggregate
#
# Copyright (c) 2014 SNMP::Info Developers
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

package SNMP::Info::Aggregate;

# 聚合链路模块 - 提供对ifStackTable聚合链路的SNMP接口
# 用于获取设备上聚合链路的配置信息

use strict;
use warnings;
use Exporter;
use SNMP::Info;

@SNMP::Info::Aggregate::ISA       = qw/SNMP::Info Exporter/;
@SNMP::Info::Aggregate::EXPORT_OK = qw/agg_ports_ifstack/;

our ( $VERSION, %MIBS, %FUNCS, %GLOBALS, %MUNGE );

$VERSION = '3.974000';

# MIB文件定义 - 使用IF-MIB获取接口堆栈信息
%MIBS = ( 'IF-MIB' => 'ifIndex', );

# 全局变量定义 - 聚合链路的全局SNMP对象
%GLOBALS = ();

# 功能函数定义 - 聚合链路相关的SNMP查询函数
%FUNCS = ();

# 数据转换函数定义 - 聚合链路数据的转换处理
%MUNGE = ();

# 聚合端口接口堆栈函数 - 获取聚合链路的端口映射关系
sub agg_ports_ifstack {
    my $dev     = shift;    # SNMP设备对象
    my $partial = shift;    # 部分查询标志（暂未使用）

    # 获取接口堆栈状态表 - 包含接口间的层次关系
    my $ifStack = $dev->ifStackStatus();

    # TODO: 如果需要部分查询，需要使用反向状态
    # 获取接口类型表 - 用于判断接口是否为聚合类型
    my $ifType = $dev->ifType();

    my $ret = {};    # 返回的端口映射哈希

    # 遍历接口堆栈状态表中的所有条目
    foreach my $idx ( keys %$ifStack ) {

        # 解析堆栈索引，格式为"上层接口.下层接口"
        my ( $higher, $lower ) = split /\./, $idx;

        # 跳过无效的接口索引（0表示无效）
        next if ( $higher == 0 or $lower == 0 );

        # 跳过不存在的接口类型
        next unless exists $ifType->{$higher} and defined $ifType->{$higher};

        # 检查上层接口是否为聚合类型
        # ieee8023adLag: IEEE 802.3ad链路聚合
        # propMultiplexor: 专有多路复用器
        if (   $ifType->{$higher} eq 'ieee8023adLag'
            or $ifType->{$higher} eq 'propMultiplexor' )
        {
            # 建立从下层接口到上层聚合接口的映射
            # 键：下层接口索引，值：上层聚合接口索引
            $ret->{$lower} = $higher;
        }
    }

    return $ret;
}

1;

__END__

=head1 NAME

SNMP::Info::Aggregate - SNMP Interface to ifStackTable Aggregated Links

=head1 AUTHOR

SNMP::Info Developers

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $info = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myrouter',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class = $info->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

This class provides access to Aggregated Links configuration on devices
supporting C<ifStackTable>.

Use or create in a subclass of SNMP::Info.  Do not use directly.

=head2 Inherited Classes

L<SNMP::Info>

=head2 Required MIBs

=over

=item F<IF-MIB>

=back

=head1 METHODS

=over 4

=item C<agg_ports_ifstack>

Returns a HASH reference mapping from slave to master port for each member of
a port bundle on the device. Keys are ifIndex of the slave ports, Values are
ifIndex of the corresponding master ports.

=back

=cut
