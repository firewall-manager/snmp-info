# SNMP::Info::Layer2::Aironet - Cisco Aironet无线设备SNMP接口模块
# 本模块提供对运行Cisco IOS的Cisco Aironet无线设备的SNMP信息获取功能
# 支持Cisco Aironet无线接入点的网络管理，包括802.11、VLAN、PoE和MBSSID功能

# 版权信息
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

package SNMP::Info::Layer2::Aironet;

use strict;
use warnings;
use Exporter;

# 导入Aironet相关的功能模块
use SNMP::Info::Layer2;          # 基础二层功能
use SNMP::Info::EtherLike;       # 以太网功能
use SNMP::Info::CiscoStats;      # Cisco统计信息功能
use SNMP::Info::CiscoConfig;     # Cisco配置功能
use SNMP::Info::CDP;             # Cisco CDP（Cisco Discovery Protocol）功能
use SNMP::Info::IEEE802dot11;    # IEEE 802.11无线功能

# 定义继承关系，继承基础二层、以太网、Cisco统计信息、Cisco配置和CDP功能
@SNMP::Info::Layer2::Aironet::ISA
    = qw/SNMP::Info::Layer2 SNMP::Info::EtherLike
    SNMP::Info::CiscoStats SNMP::Info::CiscoConfig SNMP::Info::CDP Exporter/;
@SNMP::Info::Layer2::Aironet::EXPORT_OK = qw//;

our ( $VERSION, %FUNCS, %GLOBALS, %MIBS, %MUNGE );

$VERSION = '3.974000';

# 定义全局变量，合并IEEE 802.11、基础二层、以太网、Cisco统计信息、Cisco配置、CDP和Aironet专用全局变量
%GLOBALS = (
    %SNMP::Info::IEEE802dot11::GLOBALS,          # IEEE 802.11全局变量
    %SNMP::Info::Layer2::GLOBALS,                # 基础二层全局变量
    %SNMP::Info::EtherLike::GLOBALS,             # 以太网全局变量
    %SNMP::Info::CiscoStats::GLOBALS,            # Cisco统计信息全局变量
    %SNMP::Info::CiscoConfig::GLOBALS,           # Cisco配置全局变量
    %SNMP::Info::CDP::GLOBALS,                   # Cisco CDP全局变量
    'serial'   => 'entPhysicalSerialNum.1',      # Aironet序列号
    'ps1_type' => 'cpoePdCurrentPowerSource',    # Aironet PoE电源类型
);

# 定义函数映射，合并IEEE 802.11、基础二层、以太网、Cisco统计信息、Cisco配置、CDP和Aironet专用函数
%FUNCS = (
    %SNMP::Info::IEEE802dot11::FUNCS,                   # IEEE 802.11函数
    %SNMP::Info::Layer2::FUNCS,                         # 基础二层函数
    %SNMP::Info::EtherLike::FUNCS,                      # 以太网函数
    %SNMP::Info::CiscoStats::FUNCS,                     # Cisco统计信息函数
    %SNMP::Info::CiscoConfig::FUNCS,                    # Cisco配置函数
    %SNMP::Info::CDP::FUNCS,                            # Cisco CDP函数
    'i_80211channel' => 'cd11IfPhyDsssCurrentChannel',  # Aironet 802.11信道
    'c_dot11subif'   => 'cDot11ClientSubIfIndex',       # Aironet 802.11客户端子接口
    'cd11_rateset'   => 'cDot11ClientDataRateSet',    # Aironet 802.11客户端数据速率集
    'cd11_txrate' => 'cDot11ClientCurrentTxRateSet', # Aironet 802.11客户端当前传输速率
    'cd11_uptime' => 'cDot11ClientUpTime',           # Aironet 802.11客户端运行时间
    'cd11_sigstrength' =>
        'cDot11ClientSignalStrength',                # Aironet 802.11客户端信号强度
    'cd11_sigqual'  => 'cDot11ClientSigQuality',      # Aironet 802.11客户端信号质量
    'cd11_rxpkt'    => 'cDot11ClientPacketsReceived', # Aironet 802.11客户端接收数据包
    'cd11_txpkt'    => 'cDot11ClientPacketsSent',     # Aironet 802.11客户端发送数据包
    'cd11_rxbyte'   => 'cDot11ClientBytesReceived',   # Aironet 802.11客户端接收字节数
    'cd11_txbyte'   => 'cDot11ClientBytesSent',       # Aironet 802.11客户端发送字节数
    'mbss_mac_addr' => 'cdot11MbssidIfMacAddress',    # Aironet MBSSID接口MAC地址
);

# 定义所需的MIB信息，合并IEEE 802.11、基础二层、以太网、Cisco统计信息、Cisco配置、CDP和Aironet专用MIB
%MIBS = (
    %SNMP::Info::IEEE802dot11::MIBS,                     # IEEE 802.11 MIB
    %SNMP::Info::Layer2::MIBS,                           # 基础二层MIB
    %SNMP::Info::EtherLike::MIBS,                        # 以太网MIB
    %SNMP::Info::CiscoStats::MIBS,                       # Cisco统计信息MIB
    %SNMP::Info::CiscoConfig::MIBS,                      # Cisco配置MIB
    %SNMP::Info::CDP::MIBS,                              # Cisco CDP MIB
    'CISCO-DOT11-IF-MIB'          => 'cd11IfAuxSsid',    # Cisco 802.11接口MIB
    'CISCO-DOT11-ASSOCIATION-MIB' =>
        'cDot11ClientSubIfIndex',                        # Cisco 802.11关联MIB
    'CISCO-DOT11-SSID-SECURITY-MIB' =>
        'cdot11SecVlanNameId',    # Cisco 802.11 SSID安全MIB
    'CISCO-VLAN-IFTABLE-RELATIONSHIP-MIB' =>
        'cviRoutedVlanIfIndex',    # Cisco VLAN接口表关系MIB
    'CISCO-POE-PD-MIB' => 'cpoePdCurrentPowerSource',    # Cisco PoE供电设备MIB
);

# 定义数据转换函数，合并IEEE 802.11、基础二层、以太网、Cisco统计信息、Cisco配置、CDP和Aironet专用转换函数
%MUNGE = (
    %SNMP::Info::IEEE802dot11::MUNGE,                    # IEEE 802.11转换函数
    %SNMP::Info::Layer2::MUNGE,                          # 基础二层转换函数
    %SNMP::Info::EtherLike::MUNGE,                       # 以太网转换函数
    %SNMP::Info::CiscoStats::MUNGE,                      # Cisco统计信息转换函数
    %SNMP::Info::CiscoConfig::MUNGE,                     # Cisco配置转换函数
    %SNMP::Info::CDP::MUNGE,                             # Cisco CDP转换函数
    'cd11_txrate'   => \&munge_cd11_txrate,        # Aironet 802.11传输速率转换
    'cd11_rateset'  => \&munge_cd11_txrate,        # Aironet 802.11速率集转换
    'mbss_mac_addr' => \&SNMP::Info::munge_mac,    # Aironet MBSSID MAC地址转换
);

# 使用802.11功率级别功能，但不将IEEE802dot11放入@ISA继承链中
# 直接引用IEEE 802.11模块的当前传输功率方法（毫瓦）
*SNMP::Info::Layer2::Aironet::dot11_cur_tx_pwr_mw
    = \&SNMP::Info::IEEE802dot11::dot11_cur_tx_pwr_mw;

# 获取Aironet设备的厂商信息
# 返回固定的Cisco厂商标识
sub vendor {

    # 抱歉，但这是事实
    return 'cisco';
}

# 获取Aironet设备的接口信息
# 使用接口描述作为接口名称
sub interfaces {
    my $aironet = shift;
    my $partial = shift;

    # 获取接口描述信息
    my $i_description = $aironet->i_description($partial);

    return $i_description;
}

# 获取Aironet设备的系统描述信息
# 在基础描述上添加实体描述信息
sub description {
    my $aironet = shift;

    # 获取基础系统描述
    my $descr = $aironet->SUPER::description();

    # 获取实体描述信息
    my $e_descr = $aironet->e_descr();

    # 如果实体描述存在，将其添加到系统描述中
    if ( defined $e_descr->{1} ) {
        if ( defined $descr ) {

            # 将实体描述和系统描述组合
            $descr = "$e_descr->{1}  $descr";
        }
        else {
            # 如果系统描述不存在，只使用实体描述
            $descr = "$e_descr->{1}";
        }
    }
    return $descr;
}

# 获取Aironet设备的接口双工模式信息
# 从EtherLike模块获取双工信息
sub i_duplex {
    my $aironet = shift;
    my $partial = shift;

    # 获取以太网双工模式信息
    my $el_duplex = $aironet->el_duplex($partial);

    my %i_duplex;

    # 遍历所有双工模式信息
    foreach my $d ( keys %$el_duplex ) {
        my $val = $el_duplex->{$d};
        next unless defined $val;

        # 根据双工模式设置接口双工状态
        $i_duplex{$d} = 'full' if $val =~ /full/i;    # 全双工
        $i_duplex{$d} = 'half' if $val =~ /half/i;    # 半双工
    }

    return \%i_duplex;
}

# 检查Aironet设备是否支持特殊功能
# IOS 12.3在cDot11ClientConfigInfoTable中引入了cDot11ClientSubIfIndex
# 它提供VLAN子接口的ifIndex（如果存在），或者主接口的ifIndex（如果没有子接口）
# 12.2版本使用Q-BRIDGE-MIB dot1qTpFdbTable，但在12.3中被移除了
sub _aironet_special {
    my $aironet = shift;

    # 获取操作系统版本
    my $os_ver = $aironet->os_ver();

    # 检查版本是否支持特殊功能（12.3及以上版本）
    if (   defined($os_ver)
        && $os_ver =~ /^(\d+)\.(\d+)(\D|$)/
        && ( ( $1 == 12 && $2 >= 3 ) || $1 > 12 ) )
    {
        return 1;
    }
}

# 解析Aironet 802.11索引
# 索引格式：{ ifIndex, cd11IfAuxSsid, cDot11ClientAddress }
# 将OID分解为接口索引、SSID和MAC地址
sub _aironet_breakout_dot11idx {
    my $oid = shift;

    # 按点分割OID
    my @parts = split( /\./, $oid );

    # 提取接口索引
    my $ifindex = shift(@parts);

    # 提取SSID长度
    my $ssidlen = shift(@parts);

    # 提取SSID（根据长度）
    my $ssid = pack( "C*", splice( @parts, 0, $ssidlen ) );

    # 提取MAC地址（剩余部分）
    my $mac = join( ":", map { sprintf "%02x", $_ } @parts );

    return ( $ifindex, $ssid, $mac );
}

# 获取Aironet设备的转发表MAC地址信息
# 根据设备版本选择不同的实现方式
sub fw_mac {
    my $aironet = shift;

    # 如果不支持特殊功能，使用Q-BRIDGE-MIB方式
    return $aironet->qb_fw_mac() unless _aironet_special($aironet);

    # 获取802.11客户端子接口信息
    my $c_dot11subif = $aironet->c_dot11subif();
    my $fw_mac       = {};

    # 遍历所有802.11客户端子接口
    foreach my $i ( keys %$c_dot11subif ) {

        # 解析索引获取接口索引、SSID和MAC地址
        my ( $ifindex, $ssid, $mac ) = _aironet_breakout_dot11idx($i);
        $fw_mac->{$i} = $mac;
    }
    return $fw_mac;
}

# 获取Aironet设备的转发表端口信息
# 根据设备版本选择不同的实现方式
sub fw_port {
    my $aironet = shift;

    # 如果不支持特殊功能，使用Q-BRIDGE-MIB方式
    return $aironet->qb_fw_port() unless _aironet_special($aironet);

    # 获取802.11客户端子接口信息
    my $c_dot11subif = $aironet->c_dot11subif();
    my $fw_port      = {};

    # 遍历所有802.11客户端子接口
    foreach my $i ( keys %$c_dot11subif ) {

        # 解析索引获取接口索引、SSID和MAC地址
        my ( $ifindex, $ssid, $mac ) = _aironet_breakout_dot11idx($i);

        # 使用子接口索引或接口索引
        $fw_port->{$i} = $c_dot11subif->{$i} || $ifindex;
    }
    return $fw_port;
}

# 获取Aironet设备的桥接端口索引信息
# 根据设备版本选择不同的实现方式
sub bp_index {
    my $aironet = shift;

    # 如果不支持特殊功能，使用原始桥接端口索引
    return $aironet->orig_bp_index() unless _aironet_special($aironet);

    # 获取802.11客户端子接口信息
    my $c_dot11subif = $aironet->c_dot11subif();
    my $bp_index     = {};

    # 遍历所有802.11客户端子接口
    foreach my $i ( keys %$c_dot11subif ) {

        # 解析索引获取接口索引、SSID和MAC地址
        my ( $ifindex, $ssid, $mac ) = _aironet_breakout_dot11idx($i);

        # 使用子接口索引或接口索引
        my ($i) = $c_dot11subif->{$i} || $ifindex;
        $bp_index->{$i} = $i;
    }
    return $bp_index;
}

###
# VLAN支持功能
###

# 获取Aironet设备的VLAN名称信息
# 从802.11安全VLAN名称ID中提取VLAN名称
sub v_name {
    my $aironet = shift;

    my $v_name = {};

    # 获取802.11安全VLAN名称ID信息
    my $vlan_nameid = $aironet->cdot11SecVlanNameId();

    # 遍历所有VLAN名称ID
    foreach my $i ( keys %$vlan_nameid ) {
        my @parts = split( /\./, $i );

        # 提取名称长度
        my $namelen = shift(@parts);

        # 将字节数组转换为字符串
        my $name = pack( "C*", @parts );
        $v_name->{$i} = $name;
    }
    return $v_name;
}

# 获取Aironet设备的VLAN索引信息
# 返回802.11安全VLAN名称ID
sub v_index {
    my $aironet = shift;

    return $aironet->cdot11SecVlanNameId();
}

# 获取Aironet设备的接口VLAN映射信息
# 返回接口索引到VLAN ID的映射
sub i_vlan {
    my $aironet = shift;

    my $i_vlan = {};

    # 获取VLAN接口表关系映射
    my $idxmap = $aironet->cviRoutedVlanIfIndex();

    # 遍历所有VLAN接口映射
    foreach my $i ( keys %$idxmap ) {
        my @parts = split( /\./, $i );

        # 将接口索引映射到VLAN ID
        $i_vlan->{ $idxmap->{$i} } = $parts[0];
    }
    return $i_vlan;
}

# 转换Aironet 802.11传输速率数据
# MIB以半兆比特为单位报告，例如5.5Mbps报告为11
sub munge_cd11_txrate {
    my $txrates = shift;

    # 解包字节数组
    my @units = unpack( "C*", $txrates );

    # 将半兆比特单位转换为兆比特
    my @rates = map {
        my $unit = $_;
        $unit *= 0.5;    # 转换为实际Mbps
    } @units;

    return \@rates;
}

# 获取Aironet设备的802.11客户端端口信息
# 从信号强度索引中提取接口信息
sub cd11_port {
    my $aironet = shift;

    # 获取802.11客户端信号强度信息
    my $cd11_sigstrength = $aironet->cd11_sigstrength();

    # 获取接口信息
    my $interfaces = $aironet->interfaces();
    my %ret;

    # 遍历所有信号强度索引
    foreach ( keys %$cd11_sigstrength ) {

        # 解析索引获取接口索引、SSID和MAC地址
        my ( $ifindex, $ssid, $mac ) = _aironet_breakout_dot11idx($_);

        # 获取对应的接口信息
        $ret{$_} = $interfaces->{$ifindex};
    }
    return \%ret;
}

# 获取Aironet设备的802.11客户端SSID信息
# 从信号强度索引中提取SSID信息
sub cd11_ssid {
    my $aironet = shift;

    # 获取802.11客户端信号强度信息
    my $cd11_sigstrength = $aironet->cd11_sigstrength();
    my %ret;

    # 遍历所有信号强度索引
    foreach ( keys %$cd11_sigstrength ) {

        # 解析索引获取接口索引、SSID和MAC地址
        my ( $ifindex, $ssid, $mac ) = _aironet_breakout_dot11idx($_);

        # 获取SSID信息
        $ret{$_} = $ssid;
    }
    return \%ret;
}

# 获取Aironet设备的802.11客户端MAC地址信息
# 从信号强度索引中提取MAC地址信息
sub cd11_mac {
    my $aironet = shift;

    # 获取802.11客户端信号强度信息
    my $cd11_sigstrength = $aironet->cd11_sigstrength();
    my %ret;

    # 遍历所有信号强度索引
    foreach ( keys %$cd11_sigstrength ) {

        # 解析索引获取接口索引、SSID和MAC地址
        my ( $ifindex, $ssid, $mac ) = _aironet_breakout_dot11idx($_);

        # 获取MAC地址信息
        $ret{$_} = $mac;
    }
    return \%ret;
}

# 映射接口I上的VLAN N到其实际的ifIndex
# 构建VLAN到接口索引的映射关系
sub _vlan_map_n_stack {
    my $aironet = shift;

    # 获取VLAN接口表关系映射
    my $vlan_idx = $aironet->cviRoutedVlanIfIndex();

    my $vlan_map = {};

    # 遍历所有VLAN接口映射
    foreach my $idx ( keys %$vlan_idx ) {

        # 分割VLAN和接口编号
        my ( $vlan, $num ) = split( /\./, $idx );

        # 构建VLAN到接口编号的映射
        $vlan_map->{$vlan}->{$num} = $vlan_idx->{$idx};
    }
    return $vlan_map;
}

# 获取Aironet设备的接口MAC地址信息
# 当使用MBSS时，ifTable报告基础MAC地址，但实际关联使用不同的MBSS MAC地址
# 这个复杂的路径似乎是获得正确覆盖所必需的
sub i_mac {
    my $aironet = shift;

    # 由于间接层次，无法使用partial参数

    # 从ifPhysAddress开始，然后覆盖
    my $mbss_mac = $aironet->orig_i_mac();

    # 获取MBSSID MAC地址信息
    my $mbss_mac_addr = $aironet->mbss_mac_addr();

    # 获取SSID到VLAN的映射
    my $ssid_vlan = $aironet->cdot11SecAuxSsidVlan();

    # 获取VLAN接口表关系映射
    my $vlan_map = $aironet->cviRoutedVlanIfIndex();

    # 获取接口堆栈状态
    my $ifstack = $aironet->ifStackStatus();

    # 构建VLAN到接口列表的映射
    my $vlan_list = {};
    foreach my $idx ( keys %$vlan_map ) {
        my ( $vlan, $num ) = split( /\./, $idx );
        push( @{ $vlan_list->{$vlan} }, $vlan_map->{$idx} );
    }

    # 构建接口堆栈映射
    my $stack = {};
    foreach my $idx ( keys %$ifstack ) {
        my ( $upper, $lower ) = split( /\./, $idx );
        $stack->{$upper}->{$lower} = $ifstack->{$idx};
    }

    # mbss_mac_addr索引是(radio, ssid)
    # ssid_vlan映射ssid->vlan
    # vlan_map映射vlan->[接口列表]
    # ifstack允许我们选择正确的接口
    foreach my $idx ( keys %$mbss_mac_addr ) {
        my ( $interface, @ssid ) = split( /\./, $idx );

        # 获取SSID对应的VLAN
        my $vlan = $ssid_vlan->{ join( ".", scalar(@ssid), @ssid ) };
        next unless defined($vlan);

        # 遍历VLAN对应的所有接口
        foreach my $vlanif ( @{ $vlan_list->{$vlan} } ) {

            # 检查接口堆栈关系
            if ( defined( $stack->{$vlanif}->{$interface} ) ) {
                $mbss_mac->{$vlanif} = $mbss_mac_addr->{$idx};
            }
        }
    }

    return $mbss_mac;
}

# 获取Aironet设备的接口SSID列表信息
# 由于间接层次，无法使用partial参数
sub i_ssidlist {
    my $aironet = shift;

    # 获取SSID行状态信息
    my $ssid_row = $aironet->cdot11SecInterfSsidRowStatus();

    # 获取SSID到VLAN的映射
    my $ssid_vlan = $aironet->cdot11SecAuxSsidVlan();

    # 如果SSID行状态或SSID VLAN映射未定义，使用备用方法
    if ( !defined($ssid_row) || !defined($ssid_vlan) ) {
        return $aironet->cd11IfAuxSsid();
    }

    my $ssidlist     = {};
    my $if_ssidcount = {};

    # 获取VLAN映射
    my $vlan_map = $aironet->_vlan_map_n_stack();

    # 遍历所有SSID行
    foreach my $idx ( keys %$ssid_row ) {

        # 只处理活跃的SSID
        next unless $ssid_row->{$idx} eq 'active';

        # ssid_row索引是radio.ssid
        my ( $interface, $ssid ) = split( /\./, $idx, 2 );
        my ( $len, @ssidt ) = split( /\./, $ssid );

        # 获取映射的接口
        my $mappedintf = $vlan_map->{ $ssid_vlan->{$ssid} }->{$interface};
        next unless $mappedintf;

        # 初始化接口SSID计数
        if ( !$if_ssidcount->{$mappedintf} ) {
            $if_ssidcount->{$mappedintf} = 1;
        }

        # 构建SSID列表索引
        my $ssidlist_idx
            = sprintf( "%s.%d", $mappedintf, $if_ssidcount->{$mappedintf} );

        # 将字节数组转换为字符串
        $ssidlist->{$ssidlist_idx} = pack( "C*", @ssidt );
        $if_ssidcount->{$mappedintf}++;
    }
    return $ssidlist;
}

# 获取Aironet设备的接口SSID广播信息
# 返回与i_ssidlist相同的索引，表示SSID是否正在广播
sub i_ssidbcast {
    my $aironet = shift;
    my $partial = shift;

    # 获取MBSSID广播信息
    my $mbss_bcast = $aironet->cdot11SecAuxSsidMbssidBroadcast();

    # 如果MBSSID广播信息未定义，使用备用方法
    if ( !defined($mbss_bcast) ) {
        return $aironet->cd11IfAuxSsidBroadcastSsid($partial);
    }

    # 构建SSID到广播状态的映射
    my $map = {};
    foreach my $key ( keys %$mbss_bcast ) {
        my (@idx) = split( /\./, $key );
        my $len = shift(@idx);
        $map->{ pack( "C*", @idx ) } = $mbss_bcast->{$key};
    }

    # 这需要返回与i_ssidlist相同的索引
    # mbss_bcast映射ssid -> 广播状态
    # 所以我们用mbss_bcast的值替换i_ssidlist的值
    my $i_ssidlist  = $aironet->i_ssidlist();
    my $i_ssidbcast = {};
    foreach my $key ( keys %$i_ssidlist ) {
        $i_ssidbcast->{$key} = $map->{ $i_ssidlist->{$key} };
    }
    return $i_ssidbcast;
}

# 获取Aironet设备的接口SSID MAC地址信息
# 返回与i_ssidlist相同的索引，表示SSID的BSSID MAC地址
sub i_ssidmac {
    my $aironet = shift;
    my $partial = shift;

    # 获取MBSSID MAC地址信息
    my $mbss_mac_addr = $aironet->mbss_mac_addr();

    # 与i_ssidbcast相同的逻辑，返回与i_ssidlist相同的索引
    my $map = {};
    foreach my $key ( keys %$mbss_mac_addr ) {
        my ( $interface, @idx ) = split( /\./, $key );
        $map->{ pack( "C*", @idx ) } = $mbss_mac_addr->{$key};
    }

    # 获取SSID列表
    my $i_ssidlist = $aironet->i_ssidlist();
    my $i_ssidmac  = {};

    # 为每个SSID获取对应的MAC地址
    foreach my $key ( keys %$i_ssidlist ) {
        $i_ssidmac->{$key} = $map->{ $i_ssidlist->{$key} };
    }
    return $i_ssidmac;
}

###
# PoE状态功能
# ps1_type是PoE注入器类型，只是一个标量值
# 状态稍微复杂一些
###

# 获取Aironet设备的PoE电源状态信息
# 返回PoE电源的功率和模式信息
sub ps1_status {
    my $aironet = shift;

    # 获取当前功率级别索引
    my $idx = $aironet->cpoePdCurrentPowerLevel();

    # 获取支持的功率信息
    my $mw = $aironet->cpoePdSupportedPower($idx);

    # 获取支持的功率模式描述
    my $descr = $aironet->cpoePdSupportedPowerMode($idx);

    # 格式化返回功率和模式信息
    return sprintf( "%.2fW (%s)", $mw->{$idx} * 0.001, $descr->{$idx} );
}

1;
__END__

=head1 NAME

SNMP::Info::Layer2::Aironet - SNMP Interface to Cisco Aironet devices running
IOS.

=head1 AUTHOR

Max Baker

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $aironet = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $aironet->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Provides interface to SNMP Data available on newer Aironet devices running
Cisco IOS.

Note there are two classes for Aironet devices :

=over

=item SNMP::Info::Layer3::Aironet

This class is for devices running Aironet software (older)

=item SNMP::Info::Layer2::Aironet

This class is for devices running Cisco IOS software (newer)

=back

For speed or debugging purposes you can call the subclass directly, but not
after determining a more specific class using the method above.

my $aironet = new SNMP::Info::Layer2::Aironet(...);

=head2 Inherited Classes

=over

=item SNMP::Info::Layer2

=item SNMP::Info::EtherLike

=item SNMP::Info::CiscoStats

=item SNMP::Info::CiscoConfig

=back

=head2 Required MIBs

=over

=item F<CISCO-DOT11-ASSOCIATION-MIB>

=item F<CISCO-DOT11-IF-MIB>

=item F<CISCO-DOT11-SSID-SECURITY-MIB>

=item F<CISCO-POE-PD-MIB>

=item F<CISCO-VLAN-IFTABLE-RELATIONSHIP-MIB>

=item Inherited Classes

MIBs required by the inherited classes listed above.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $aironet->vendor()

Returns 'cisco'

=item $aironet->description()

System description. Adds info from method e_descr() from SNMP::Info::Entity

=back

=head2 Globals imported from SNMP::Info::Layer2

See documentation in L<SNMP::Info::Layer2/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::EtherLike

See documentation in L<SNMP::Info::EtherLike/"GLOBALS"> for details.

=head1 TABLE METHODS

=over

=item $aironet->cd11_port()

Returns radio interfaces.

=item $aironet->cd11_mac()

Returns client radio interface MAC addresses.

=item $aironet->cd11_ssid()

Returns radio interface ssid.

=item $aironet->dot11_cur_tx_pwr_mw()

Current transmit power, in milliwatts, of the radio interface.

=back

=head2 Overrides

=over

=item $aironet->interfaces()

Uses the i_description() field.

=item $aironet->i_mac()

MAC address of the interface. Note this is just the MAC of the port, not
anything connected to it.

=item $aironet->i_duplex()

Crosses information from SNMP::Info::EtherLike to get duplex info for
interfaces.

=item $aironet->bp_index()

Returns reference to hash of bridge port table entries map back to interface
identifier (iid)

=item $aironet->fw_mac()

Returns reference to hash of forwarding table MAC Addresses

=item $aironet->fw_port()

Returns reference to hash of forwarding table entries port interface
identifier (iid)

=item $aironet->i_vlan()

Returns a mapping between C<ifIndex> and the PVID or default VLAN.

=item $aironet->v_index()

Returns VLAN IDs

=item $aironet->v_name()

Returns VLAN names

=item $aironet->i_ssidlist()

Returns a list of SSIDs associated with interfaces.  This function
is C<MBSSID> aware, so when using C<MBSSID> can map SSIDs to the sub-interface
to which they belong.

=item $aironet->i_ssidbcast()

With the same keys as i_ssidlist, returns whether the given SSID is
being broadcast.

=item $aironet->i_ssidmac()

With the same keys as i_ssidlist, returns the Basic service set
identification (BSSID), MAC address, the AP is using for the SSID.

=item $aironet ps1_status()

Returns the PoE injector status based on C<cpoePdSupportedPower> and
C<cpoePdSupportedPowerMode>.

=back

=head2 Table Methods imported from SNMP::Info::Layer2

See documentation in L<SNMP::Info::Layer2/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::EtherLike

See documentation in L<SNMP::Info::EtherLike/"TABLE METHODS"> for details.

=head1 Data Munging Callback Subroutines

=over

=item $aironet->munge_cd11_txrate()

Converts units of half a megabit to human readable string.

=back

=cut
