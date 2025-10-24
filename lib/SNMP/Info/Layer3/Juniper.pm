# SNMP::Info::Layer3::Juniper - Juniper三层设备SNMP接口模块
#
# 本模块提供对Juniper JUNOS设备的SNMP信息获取功能
# 支持路由器、交换机和防火墙设备的网络管理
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

package SNMP::Info::Layer3::Juniper;

use strict;
use warnings;
use Exporter;
use SNMP::Info::Layer3;    # 基础三层功能

# 定义继承关系
@SNMP::Info::Layer3::Juniper::ISA       = qw/SNMP::Info::Layer3 Exporter/;
@SNMP::Info::Layer3::Juniper::EXPORT_OK = qw//;

our ( $VERSION, $DEBUG, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并基础三层MIB和Juniper专用MIB
%MIBS = (
    %SNMP::Info::Layer3::MIBS,
    'JUNIPER-CHASSIS-DEFINES-MIB' => 'jnxChassisDefines',     # Juniper机箱定义MIB
    'JUNIPER-MIB'                 => 'jnxBoxAnatomy',         # Juniper机箱解剖MIB
    'JUNIPER-IF-MIB'              => 'ifChassisLogicalUnit',  # Juniper接口MIB
    'JUNIPER-VIRTUALCHASSIS-MIB'  => 'jnxVirtualChassisMemberTable', # 虚拟机箱MIB
    'JUNIPER-VLAN-MIB'            => 'jnxVlanMIBObjects',   # Juniper VLAN MIB
    'JUNIPER-L2ALD-MIB'           => 'jnxL2aldVlanFdbId',   # 二层地址学习MIB
);

# 定义全局变量映射，合并基础三层全局变量和Juniper专用变量
%GLOBALS = (
    %SNMP::Info::Layer3::GLOBALS,
    'serial'    => 'jnxBoxSerialNo',                        # 设备序列号
    'mac'       => 'dot1dBaseBridgeAddress',                # 网桥MAC地址
    'box_descr' => 'jnxBoxDescr',                           # 设备描述
    'version'   => 'jnxVirtualChassisMemberSWVersion',      # 软件版本
    'vc_model'  => 'jnxVirtualChassisMemberModel',          # 虚拟机箱型号
);

# 定义函数映射，合并基础三层和Juniper专用函数
%FUNCS = (
    %SNMP::Info::Layer3::FUNCS,                             # 基础三层函数

    # JUNIPER-VLAN-MIB::jnxExVlanPortGroupTable - Juniper VLAN端口组表
    'i_trunk' => 'jnxExVlanPortAccessMode',                 # 端口访问模式

    # JUNIPER-MIB - Juniper基础MIB
    'e_contents_type'   => 'jnxContentsType',               # 内容类型
    'e_containers_type' => 'jnxContainersType',             # 容器类型
    'e_hwver'           => 'jnxContentsRevision',           # 硬件版本

    # JUNIPER-VLAN-MIB::jnxExVlanTable - Juniper扩展VLAN表
    'jnx_v_name'  => 'jnxExVlanName',                       # VLAN名称
    'jnx_v_index' => 'jnxExVlanTag',                        # VLAN标签
    'jnx_v_type'  => 'jnxExVlanType',                       # VLAN类型

    # JUNIPER-L2ALD-MIB::jnxL2aldVlanTable - Juniper二层地址学习VLAN表
    # 用于增强二层软件（ELS）
    # 在新交换机中替换JUNIPER-VLAN-MIB::jnxExVlanTable
    'jnx_els_v_name'   => 'jnxL2aldVlanName',     # ELS VLAN名称
    'jnx_els_v_index'  => 'jnxL2aldVlanTag',      # ELS VLAN标签
    'jnx_els_v_type'   => 'jnxL2aldVlanType',     # ELS VLAN类型
    'jnx_els_v_fdb_id' => 'jnxL2aldVlanFdbId',    # ELS VLAN FDB ID

    # JUNIPER-IF-MIB::ifChassisTable - Juniper接口机箱表
    'i_logical_unit' => 'ifChassisLogicalUnit',    # 机箱逻辑单元
);

# 定义数据转换函数映射，合并基础三层和Juniper专用转换函数
%MUNGE = (
    %SNMP::Info::Layer3::MUNGE,                           # 基础三层数据转换
    'e_containers_type' => \&SNMP::Info::munge_e_type,    # 容器类型转换
    'e_contents_type'   => \&SNMP::Info::munge_e_type,    # 内容类型转换
);

# 返回厂商名称
sub vendor {
    return 'juniper';
}

# 返回操作系统名称
sub os {
    return 'junos';
}

# 获取设备支持的网络层次
# 检查设备是否支持L2（数据链路层）和L3（网络层）功能
sub layers {
    my $juniper = shift;

    # 从父类获取基础层次信息
    # 格式通常是"00000000"，每一位代表一个网络层次
    my $layers = $juniper->SUPER::layers();

    # 某些Juniper型号不能正确报告L2支持
    # 通过检查转发MAC地址表来验证L2功能
    my $macs = $juniper->fw_mac();

    # 如果找到MAC地址，说明设备支持L2功能
    if ( keys %$macs ) {

        # 将第7位（L2位）设置为1，表示支持L2
        # substr $layers, 6, 1, "1" 将第7个字符替换为"1"
        my $l = substr $layers, 6, 1, "1";
    }

    # 返回更新后的层次信息
    return $layers;
}

# 获取Juniper设备的操作系统版本
# 从多个来源尝试获取JUNOS版本信息
sub os_ver {
    my $juniper = shift;

    # 获取系统描述信息
    # sysDescr: 系统描述，通常包含版本信息
    my $sys_descr = $juniper->description() || '';

    # 获取LLDP系统描述信息
    # lldpLocSysDesc: LLDP本地系统描述，也可能包含版本信息
    my $lldp_descr = $juniper->lldp_sysdesc() || '';

    # 首先尝试从专用版本字段获取
    my $ver = $juniper->version() || '';
    if ( not $ver eq '' ) {
        return $ver;
    }

    # 如果专用版本字段为空，尝试从描述信息中解析
    foreach my $descr ( $sys_descr, $lldp_descr ) {

        # 匹配JUNOS内核版本格式：kernel JUNOS 12.1R1.9
        if ( $descr =~ m/kernel JUNOS ([^,\s]+)/ ) {
            return $1;
        }

        # 匹配通用版本格式：version 12.1R1.9
        elsif ( $descr =~ m/version\s(\S+)\s/ ) {
            return $1;
        }
    }

    # 如果所有方法都失败，返回undef
    return;
}

# 获取Juniper设备的型号信息
# 支持虚拟机箱和传统设备的型号识别
sub model {
    my $l3 = shift;
    my $id = $l3->id();

    # 首先尝试从虚拟机箱模型字段获取型号
    # vc_model()返回虚拟机箱成员型号信息
    my $mod = $l3->vc_model() || '';

    # 如果虚拟机箱型号存在，直接返回（转换为大写）
    if ( not $mod eq '' ) {
        return uc $mod;
    }

    # 回退到传统方法：使用sysObjectID
    # 检查设备是否支持sysObjectID
    unless ( defined $id ) {

        # 在调试模式下输出警告信息
        print
            " SNMP::Info::Layer3::Juniper::model() - Device does not support sysObjectID\n"
            if $l3->debug();
        return;
    }

    # 使用SNMP对象ID翻译功能获取型号名称
    my $model = &SNMP::translateObj($id);

    # 如果翻译失败，返回原始ID
    return $id unless defined $model;

    # 移除Juniper产品名称前缀，只保留型号部分
    # 例如：jnxProductNameMX240 -> MX240
    $model =~ s/^jnxProductName//i;
    return $model;
}

# 重写Layer3.pm的序列号函数
# 返回Juniper设备的序列号
sub serial {
    my $juniper = shift;
    return $juniper->orig_serial();
}

# 获取接口中继模式
# 返回接口的VLAN访问模式映射
sub i_trunk {
    my $juniper = shift;
    my $partial = shift;

    # 获取Juniper扩展VLAN端口访问模式
    my $access = $juniper->jnxExVlanPortAccessMode($partial);

    my %i_trunk;

    # 遍历所有接口，转换键格式
    foreach ( keys %$access ) {
        my $old_key = $_;
        my $new_key = $old_key;

        # 提取端口号部分，格式：slot.port -> port
        $new_key = $1 if m/^\d+\.(\d+)$/;
        $i_trunk{$new_key} = $access->{$old_key};
    }

    # 返回接口中继模式哈希表
    # 键：接口索引，值：访问模式
    return \%i_trunk;
}

# 获取FDB索引映射
# 注意：对于需要区分新ELS和旧型号的VLAN方法，我们首先尝试新方法
# 假设它们更常见，以节省网络查询。短路操作依赖于叶子不存在和SNMP查询返回undef
sub qb_fdb_index {
    my $juniper = shift;
    my $partial = shift;

    # 首先尝试使用ELS VLAN索引
    my $v_index = $juniper->jnx_els_v_index($partial);

    # 如果ELS索引可用且有数据，使用ELS方法
    if ( ref {} eq ref $v_index and scalar keys %$v_index ) {
        my $fdb_index    = $juniper->jnx_els_v_fdb_id($partial);
        my $qb_fdb_index = {};

        # 遍历所有VLAN，建立FDB ID到VLAN的映射
        for my $key ( keys(%$v_index) ) {
            my $vlan = $v_index->{$key};
            next unless defined $vlan;
            my $fdb = $fdb_index->{$key};
            next unless defined $fdb;
            $qb_fdb_index->{$fdb} = $vlan;
        }
        return $qb_fdb_index;
    }

    # 如果ELS方法失败，回退到传统方法
    $juniper->jnx_v_index($partial);
}

# 获取VLAN类型
# 优先使用ELS方法，回退到传统方法
sub v_type {
    my $juniper = shift;
    my $partial = shift;

    return $juniper->jnx_els_v_type($partial)
        || $juniper->jnx_v_type($partial);
}

# 获取VLAN索引
# 优先使用ELS方法，回退到传统方法
sub v_index {
    my ($juniper) = shift;
    my ($partial) = shift;

    return $juniper->jnx_els_v_index($partial)
        || $juniper->jnx_v_index($partial);
}

# 获取接口VLAN映射
# 返回ifIndex和PVID或默认VLAN之间的映射
sub i_vlan {
    my $juniper = shift;
    my $partial = shift;

    # 获取网桥端口索引和接口类型
    my $index = $juniper->bp_index() || {};
    my $types = $juniper->i_type()   || {};

    # 如果给定partial，它将是ifIndex，我们需要使用dot1dBasePort
    if ($partial) {
        my %r_index = reverse %$index;
        $partial = $r_index{$partial};
    }

    # 获取VLAN索引、端口VLAN和基础VLAN信息
    my $v_index = $juniper->v_index()           || {};
    my $i_pvid  = $juniper->qb_i_vlan($partial) || {};
    my $i_vlan  = $juniper->SUPER::i_vlan()     || {};

    # 遍历所有网桥端口，建立VLAN映射
    foreach my $bport ( keys %$i_pvid ) {
        my $q_vlan = $i_pvid->{$bport};
        my $vlan   = $q_vlan;

        # 使用defined检查，因为VLAN可能为零
        $vlan = $v_index->{$q_vlan} if defined $v_index->{$q_vlan};
        my $ifindex = $index->{$bport};
        unless ( defined $ifindex ) {
            print "  Port $bport has no bp_index mapping. Skipping.\n"
                if $DEBUG;
            next;
        }
        $i_vlan->{$ifindex} = $vlan;
    }

    # 添加逻辑单元信息
    my $i_unit = $juniper->ifChassisLogicalUnit();
    foreach my $ifindex ( keys %$i_unit ) {
        my $type = $types->{$ifindex} or next;
        next unless $type eq 'l2vlan';

        # XXX 不确定为什么这里要减1？！
        my $vlan = $i_unit->{$ifindex} - 1 or next;
        $i_vlan->{$ifindex} = $vlan;
    }

    # 返回接口VLAN映射哈希表
    # 键：接口索引，值：VLAN ID
    return $i_vlan;
}

# 获取VLAN名称
# 优先使用ELS方法，回退到传统方法
sub v_name {
    my $juniper = shift;

    return $juniper->jnx_els_v_name() || $juniper->jnx_v_name();
}

# Index doesn't use VLAN ID, so override the HOA private method here to
# correct the mapping
sub _vlan_hoa {
    my $juniper = shift;
    my ( $v_ports, $partial ) = @_;

    my $index   = $juniper->bp_index();
    my $v_index = $juniper->v_index($partial);

    my $vlan_hoa = {};
    foreach my $idx ( keys %$v_ports ) {
        next unless ( defined $v_ports->{$idx} );
        my $portlist = $v_ports->{$idx};
        my $ret      = [];
        my $vlan_ndx;

        # Strip TimeFilter if we're using VlanCurrentTable
        ( $vlan_ndx = $idx ) =~ s/^\d+\.//;

        # Convert portlist bit array to bp_index array
        for ( my $i = 0; $i <= $#$portlist; $i++ ) {
            push( @{$ret}, $i + 1 ) if ( @$portlist[$i] );
        }

        #Create HoA ifIndex -> VLAN array
        foreach my $port ( @{$ret} ) {
            my $ifindex = $index->{$port};
            next unless ( defined($ifindex) );    # shouldn't happen
            next if ( defined $partial and $ifindex !~ /^$partial$/ );
            push( @{ $vlan_hoa->{$ifindex} }, $v_index->{$vlan_ndx} );
        }
    }
    return $vlan_hoa;
}

# Older switches use RFC 4363 standard PortList definition, newer ELS switches
# return an ASCII-encoded, comma separated string of port indexes - wow
sub i_vlan_membership {
    my $juniper = shift;
    my $partial = shift;

    # Use presence of JUNIPER-VLAN-MIB::jnxExVlanTag to indicate if we should
    # treat as RFC 4363 standard PortList
    my $old_index = $juniper->jnx_v_index();

    if ( scalar keys %$old_index ) {
        return $juniper->SUPER::i_vlan_membership($partial);
    }

    my $res;

    # This isn't a PortList so use _raw to prevent munge
    my $v_ports = $juniper->qb_cv_egress_raw($partial)
        || $juniper->qb_v_egress_raw($partial);
    my $bp_index = $juniper->bp_index();

    foreach my $vlan ( keys %$v_ports ) {
        my @bp_indexes = split /,/, $v_ports->{$vlan};
        foreach my $idx (@bp_indexes) {
            if ( !exists $bp_index->{$idx} ) {
                print "  VLAN $vlan has no bp_index mapping. Skipping.\n"
                    if $DEBUG;
                next;
            }
            push @{ $res->{ $bp_index->{$idx} } }, $vlan;
        }
    }
    return $res;
}

sub i_vlan_membership_untagged {
    my $juniper = shift;
    my $partial = shift;

    # Use presence of JUNIPER-VLAN-MIB::jnxExVlanTag to indicate if we should
    # treat as RFC 4363 standard PortList
    my $old_index = $juniper->jnx_v_index() || {};

    if ( scalar keys %$old_index ) {
        return $juniper->SUPER::i_vlan_membership_untagged($partial);
    }

    my $types = $juniper->i_type() || {};
    my $res   = {};

    # This isn't a PortList so use _raw to prevent munge
    my $v_ports = $juniper->qb_cv_untagged_raw($partial)
        || $juniper->qb_v_untagged_raw($partial);
    my $bp_index = $juniper->bp_index();

    foreach my $vlan ( keys %$v_ports ) {
        my @bp_indexes = split /,/, $v_ports->{$vlan};
        foreach my $idx (@bp_indexes) {
            if ( !exists $bp_index->{$idx} ) {
                print
                    "  untagged VLAN $vlan has no bp_index mapping. Skipping.\n"
                    if $DEBUG;
                next;
            }
            push @{ $res->{ $bp_index->{$idx} } }, $vlan;
        }
    }

    # add in i_logical_unit
    my $i_unit = $juniper->ifChassisLogicalUnit();
    foreach my $ifindex ( keys %$i_unit ) {
        my $type = $types->{$ifindex} or next;
        next unless $type eq 'l2vlan';

        # XXX not sure why this is off by one?!
        my $vlan = $i_unit->{$ifindex} - 1 or next;
        push @{ $res->{$ifindex} }, $vlan;
    }

    return $res;
}

# Pseudo ENTITY-MIB methods

# This class supports both virtual chassis (stackable) and physical chassis
# based devices, identify if we have a virtual chassis so that we return
# appropriate entPhysicalClass and correct ordering

sub _e_is_virtual {
    my $juniper = shift;

    my $v_test = $juniper->jnxVirtualChassisMemberRole() || {};

    #If we are functioning as a stack someone should be master
    foreach my $iid ( keys %$v_test ) {
        my $role = $v_test->{$iid};
        return 1 if ( $role =~ /master/i );
    }
    return 0;
}

sub _e_virtual_index {
    my $juniper = shift;

    my $containers = $juniper->jnxContainersWithin()         || {};
    my $members    = $juniper->jnxVirtualChassisMemberRole() || {};

    my %v_index;
    foreach my $key ( keys %$containers ) {
        foreach my $member ( keys %$members ) {

            # Virtual chassis members start at zero
            $member++;

            # We will be duplicating and eliminating some keys,
            # but this is for the benefit of e_parent()
            my $index = sprintf( "%02d", $key )
                . sprintf( "%02d", $member ) . "0000";
            my $iid = "$key\.$member\.0\.0";
            $v_index{$iid} = $index;
        }
        unless ( $containers->{$key} ) {
            my $index = sprintf( "%02d", $key ) . "000000";
            $v_index{$key} = $index;
        }
    }
    return \%v_index;
}

sub e_index {
    my $juniper = shift;

    my $contents   = $juniper->jnxContentsDescr()   || {};
    my $containers = $juniper->jnxContainersDescr() || {};
    my $virtuals   = $juniper->_e_virtual_index()   || {};
    my $is_virtual = $juniper->_e_is_virtual();

    # Format into consistent integer format so that numeric sorting works
    my %e_index;
    if ($is_virtual) {
        foreach my $key ( keys %$virtuals ) {
            $e_index{$key} = $virtuals->{$key};
        }
    }
    else {
        foreach my $key ( keys %$containers ) {
            $e_index{$key} = sprintf( "%02d", $key ) . "000000";
        }
    }
    foreach my $key ( keys %$contents ) {
        $e_index{$key}
            = join( '', map { sprintf "%02d", $_ } split /\./, $key );
    }

    return \%e_index;
}

sub e_class {
    my $juniper = shift;

    my $e_index    = $juniper->e_index()            || {};
    my $fru_type   = $juniper->jnxFruType()         || {};
    my $c_type     = $juniper->jnxContainersDescr() || {};
    my $is_virtual = $juniper->_e_is_virtual();

    my %e_class;
    foreach my $iid ( keys %$e_index ) {

        my $type      = $fru_type->{$iid} || 0;
        my $container = $c_type->{$iid}   || 0;

        if ( $type =~ /power/i ) {
            $e_class{$iid} = 'powerSupply';
        }
        elsif ( $type =~ /fan/i ) {
            $e_class{$iid} = 'fan';
        }
        elsif ($type) {
            $e_class{$iid} = 'module';
        }

        # Shouldn't get here if we have type which means
        # we only have container, chassis, and stack left
        elsif ( ( $container =~ /chassis/i ) and ( !$is_virtual ) ) {
            $e_class{$iid} = 'chassis';
        }
        elsif ( ( $container =~ /chassis/i ) and ($is_virtual) ) {
            $e_class{$iid} = 'stack';
        }

        # Were calling the second level chassis a container in the case
        # of a virtual chassis but not sure that it really matters
        else {
            $e_class{$iid} = 'container';
        }
    }
    return \%e_class;
}

sub e_descr {
    my $juniper = shift;

    my $e_index    = $juniper->e_index() || {};
    my $box_descr  = $juniper->box_descr;
    my $contents   = $juniper->jnxContentsDescr()   || {};
    my $containers = $juniper->jnxContainersDescr() || {};

    my %e_descr;
    foreach my $iid ( keys %$e_index ) {

        my $content_descr   = $contents->{$iid}   || 0;
        my $container_descr = $containers->{$iid} || 0;

        if ($content_descr) {
            $e_descr{$iid} = $content_descr;
        }
        elsif ( $container_descr and $container_descr !~ /chassis/ ) {
            $e_descr{$iid} = $container_descr;
        }
        elsif ( $container_descr and $container_descr =~ /chassis/ ) {
            $e_descr{$iid} = $box_descr;
        }

        # We should only be left with virtual entries created in
        # _e_virtual_index()
        elsif ( $iid =~ /^(\d+)\.(\d+)(\.0)+?/ ) {
            my $descr = $containers->{$1};
            $e_descr{$iid} = $descr;
        }

        # Anything past here undef
    }
    return \%e_descr;
}

sub e_serial {
    my $juniper = shift;

    my $e_index    = $juniper->e_index()             || {};
    my $serials    = $juniper->jnxContentsSerialNo() || {};
    my $e_class    = $juniper->e_class()             || {};
    my $is_virtual = $juniper->_e_is_virtual();
    my $box_serial = $juniper->serial();

    my %e_serial;
    foreach my $iid ( keys %$e_index ) {
        my $serial = $serials->{$iid} || '';
        my $class  = $e_class->{$iid} || '';

        # Chassis serial number is seperate on true chassis
        # Virtual chassis (stack) report master switch serial
        if ( !$is_virtual and ( $class =~ /chassis/i ) ) {
            $e_serial{$iid} = $box_serial;
        }
        elsif ( ( $serial !~ /^\w/ ) or ( $serial =~ /builtin/i ) ) {
            next;
        }
        else {
            $e_serial{$iid} = $serial;
        }
    }
    return \%e_serial;
}

sub e_fru {
    my $juniper = shift;

    my $e_index = $juniper->e_index()           || {};
    my $frus    = $juniper->jnxContentsPartNo() || {};

    my %e_fru;
    foreach my $iid ( keys %$e_index ) {
        my $fru = $frus->{$iid} || '';
        if ( ( $fru !~ /^\w/ ) or ( $fru =~ /builtin/i ) ) {
            $e_fru{$iid} = "false";
        }
        else {
            $e_fru{$iid} = "true";
        }
    }
    return \%e_fru;
}

sub e_type {
    my $juniper = shift;

    my $e_index    = $juniper->e_index()           || {};
    my $contents   = $juniper->e_contents_type()   || {};
    my $containers = $juniper->e_containers_type() || {};

    my %e_type;
    foreach my $iid ( keys %$e_index ) {

        my $content_type   = $contents->{$iid}   || 0;
        my $container_type = $containers->{$iid} || 0;

        if ($content_type) {
            $content_type =~ s/\.0//;
            $e_type{$iid} = $content_type;
        }
        elsif ($container_type) {
            $container_type =~ s/\.0//;
            $e_type{$iid} = $container_type;
        }

        # We should only be left with virtual entries created in
        # _e_virtual_index()
        elsif ( $iid =~ /^(\d+)\.(\d+)(\.0)+?/ ) {
            my $descr = $containers->{$1};
            $descr =~ s/\.0//;
            $e_type{$iid} = $descr;
        }

        # Anything past here undef
    }
    return \%e_type;
}

sub e_vendor {
    my $juniper = shift;

    my $e_idx = $juniper->e_index() || {};

    my %e_vendor;
    foreach my $iid ( keys %$e_idx ) {
        $e_vendor{$iid} = 'juniper';
    }
    return \%e_vendor;
}

sub e_pos {
    my $juniper = shift;

    # We could look at index levels, but this will work as well
    return $juniper->e_index();
}

sub e_parent {
    my $juniper = shift;

    my $e_idx      = $juniper->e_index()             || {};
    my $c_within   = $juniper->jnxContainersWithin() || {};
    my $e_descr    = $juniper->e_descr()             || {};
    my $is_virtual = $juniper->_e_is_virtual();

    my %e_parent;
    foreach my $iid ( keys %$e_idx ) {
        next unless $iid;

        my ( $idx, $l1, $l2, $l3 ) = split /\./, $iid;
        my $within = $c_within->{$idx};
        my $descr  = $e_descr->{$iid};

        if ( !$is_virtual and ( $iid =~ /^(\d+)\.\d+/ ) ) {
            $e_parent{$iid} = sprintf( "%02d", $1 ) . "000000";
        }
        elsif ( $is_virtual
            and ( $descr =~ /chassis/i )
            and ( $iid   =~ /^(\d+)\.(\d+)(\.0)+?/ ) )
        {
            $e_parent{$iid} = sprintf( "%02d", $1 ) . "000000";
        }
        elsif ( $is_virtual and ( $iid =~ /^(\d+)\.(\d+)(\.0)+?/ ) ) {
            $e_parent{$iid}
                = sprintf( "%02d", $within ) . sprintf( "%02d", $2 ) . "0000";
        }
        elsif ( $is_virtual and ( $iid =~ /^(\d+)\.(\d+)\.[1-9]+/ ) ) {
            $e_parent{$iid}
                = sprintf( "%02d", $1 ) . sprintf( "%02d", $2 ) . "0000";
        }
        elsif ( defined $within and $iid =~ /\d+/ ) {
            $e_parent{$iid} = sprintf( "%02d", $within ) . "000000";
        }
        else {
            next;
        }
    }
    return \%e_parent;
}

sub peth_port_ifindex {
    my $peth    = shift;
    my $partial = shift;

    my $peth_port_ifindex = {};
    my $i_descr           = $peth->i_description();

# Juniper doesn't have a translator, but the ports follow a standardized layout.
# Only the power status from the first member in a virtual chassis is reported.
    foreach my $i ( keys %$i_descr ) {

        # Juniper's port numbering is PHYS-FPC/PIC/PORT, only looking at PIC 0
        if ( $i_descr->{$i} =~ m/^(fe|ge|xe|et)-(\d+)\/(0)\/(\d+)$/ ) {

    # Juniper port numbering begins at 0, but for PowerEthernet it begins at 1
            my $mod  = $2 + 1;
            my $port = $4 + 1;
            $peth_port_ifindex->{"$mod.$port"} = $i;
        }
    }
    return $peth_port_ifindex;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer3::Juniper - SNMP Interface to L3 Juniper Devices

=head1 AUTHOR

Bill Fenner

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $juniper = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myrouter',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $juniper->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for Juniper Devices running JUNOS

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=back

=head2 Required MIBs

=over

=item F<JUNIPER-VLAN-MIB> dated "200901090000Z" or later.

=item F<JUNIPER-CHASSIS-DEFINES-MIB>

=item F<JUNIPER-MIB>

=item F<JUNIPER-VIRTUALCHASSIS-MIB>

=item F<JUNIPER-L2ALD-MIB>

=back

=head2 Inherited Classes' MIBs

See L<SNMP::Info::Layer3/"Required MIBs"> for its own MIB requirements.

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $juniper->vendor()

Returns 'juniper'

=item $juniper->os()

Returns 'junos'

=item $juniper->layers()

Checks forwarding table for Layer 2 support since some routers with switches
do not report layers properly.

=item $juniper->os_ver()

Returns the software version extracted first from C<sysDescr> or
C<lldpLocSysDesc> if not available in C<sysDescr>.

=item $juniper->model()

Returns the model from C<sysObjectID>, with C<jnxProductName> removed from the
beginning.

=item $juniper->serial()

Returns serial number

(C<jnxBoxSerialNo>)

=item $juniper->mac()

Returns the MAC address used by this bridge when it must be referred
to in a unique fashion.

(C<dot1dBaseBridgeAddress>)

=item $juniper->box_descr()

The name, model, or detailed description of the device.

(C<jnxBoxDescr>)

=item $juniper->version()

(C<jnxVirtualChassisMemberSWVersion>)

=item $juniper->vc_model()

(C<jnxVirtualChassisMemberModel>)

=back

=head2 Globals imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=over

=item $juniper->qb_fdb_index()

Returns reference to hash: key = FDB ID, value = VLAN ID.

=item $juniper->v_index()

Returns (C<jnxL2aldVlanTag>) or (C<jnxExVlanTag>) depending upon switch
software version

=item $juniper->v_name()

Returns (C<jnxL2aldVlanName>) or (C<jnxExVlanName>) depending upon switch
software version

=item $juniper->v_type()

Returns (C<jnxL2aldVlanType>) or (C<jnxExVlanType>) depending upon switch
software version

=item $juniper->i_trunk()

(C<jnxExVlanPortAccessMode>)

=item $juniper->i_vlan()

Returns a mapping between C<ifIndex> and the PVID or default VLAN.

=item $juniper->i_vlan_membership()

Returns reference to hash of arrays: key = C<ifIndex>, value = array of VLAN
IDs.  These are the VLANs which are members of the egress list for the port.

=item $juniper->i_vlan_membership_untagged()

Returns reference to hash of arrays: key = C<ifIndex>, value = array of VLAN
IDs.  These are the VLANs which are members of the untagged egress list for
the port.

=item $juniper->peth_port_ifindex()

Returns reference to a hash: key= PowerEthernet MIB interface number,
value = C<ifIndex>. As Juniper does not provide a mapping function,
this does it manually.
For example, ge-0/0/1 registers as PowerEthernet interface '1.2'

=back

=head2 Pseudo F<ENTITY-MIB> information

These methods emulate F<ENTITY-MIB> Physical Table methods using
F<JUNIPER-MIB> and F<JUNIPER-VIRTUALCHASSIS-MIB>.

=over

=item $juniper->e_index()

Returns reference to hash.  Key: IID, Value: Integer, Indices are combined
into a eight digit integer, each index is two digits padded with leading zero
if required.

=item $juniper->e_class()

Returns reference to hash.  Key: IID, Value: General hardware type.

=item $juniper->e_descr()

Returns reference to hash.  Key: IID, Value: Human friendly name

=item $juniper->e_hwver()

Returns reference to hash.  Key: IID, Value: Hardware version

=item $juniper->e_vendor()

Returns reference to hash.  Key: IID, Value: juniper

=item $juniper->e_serial()

Returns reference to hash.  Key: IID, Value: Serial number

=item $juniper->e_pos()

Returns reference to hash.  Key: IID, Value: The relative position among all
entities sharing the same parent.

=item $juniper->e_type()

Returns reference to hash.  Key: IID, Value: Type of component/sub-component
as defined in F<JUNIPER-CHASSIS-DEFINES-MIB>.

=item $juniper->e_parent()

Returns reference to hash.  Key: IID, Value: The value of e_index() for the
entity which 'contains' this entity.  A value of zero indicates	this entity
is not contained in any other entity.

=item $entity->e_fru()

BOOLEAN. Is a Field Replaceable unit?

(C<entPhysicalFRU>)

=back

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=cut
