# SNMP::Info::Entity
#
# Copyright (c) 2008 Max Baker changes from version 0.8 and beyond.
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

package SNMP::Info::Entity;

# 实体管理模块 - 提供对ENTITY-MIB的SNMP接口
# 用于获取网络设备的物理实体信息，如模块、端口、机箱等

use strict;
use warnings;
use Exporter;
use SNMP::Info;

@SNMP::Info::Entity::ISA       = qw/SNMP::Info Exporter/;
@SNMP::Info::Entity::EXPORT_OK = qw//;

our ( $VERSION, %MIBS, %FUNCS, %GLOBALS, %MUNGE );

$VERSION = '3.974000';

# MIB文件定义 - 使用ENTITY-MIB获取物理实体序列号
%MIBS = ( 'ENTITY-MIB' => 'entPhysicalSerialNum' );

# 全局变量映射 - 实体模块没有全局变量
%GLOBALS = ();

# 函数映射表 - 定义实体表方法到SNMP MIB对象的映射
%FUNCS = (
    'e_alias'  => 'entPhysicalAlias',             # 实体别名
    'e_class'  => 'entPhysicalClass',             # 实体类别
    'e_descr'  => 'entPhysicalDescr',             # 实体描述
    'e_fwver'  => 'entPhysicalFirmwareRev',       # 固件版本
    'e_fru'    => 'entPhysicalIsFRU',             # 是否为现场可更换单元
    'e_hwver'  => 'entPhysicalHardwareRev',       # 硬件版本
    'e_id'     => 'entPhysicalAssetID',           # 资产ID
    'e_map'    => 'entAliasMappingIdentifier',    # 别名映射标识符
    'e_model'  => 'entPhysicalModelName',         # 实体型号
    'e_name'   => 'entPhysicalName',              # 实体名称
    'e_parent' => 'entPhysicalContainedIn',       # 父实体
    'e_pos'    => 'entPhysicalParentRelPos',      # 相对位置
    'e_serial' => 'entPhysicalSerialNum',         # 序列号
    'e_swver'  => 'entPhysicalSoftwareRev',       # 软件版本
    'e_type'   => 'entPhysicalVendorType',        # 厂商类型
    'e_vendor' => 'entPhysicalMfgName',           # 制造商名称
);

# 数据格式化映射 - 实体类型OID转换为对象名称
%MUNGE = ( 'e_type' => \&SNMP::Info::munge_e_type, );

# entPhysicalIndex不可访问，创建此方法以方便其他类中的模拟方法

sub e_index {

    # 实体索引方法 - 返回实体表的索引映射
    # 由于entPhysicalIndex不可直接访问，通过entPhysicalDescr来获取索引
    my $entity  = shift;
    my $partial = shift;

    # 强制使用MIB叶子节点以避免伪类中的继承问题
    my $e_descr = $entity->entPhysicalDescr($partial);

    return unless ($e_descr);

    my %e_index;

    # 遍历描述信息，创建索引映射
    foreach my $iid ( keys %$e_descr ) {
        $e_index{$iid} = $iid;
    }
    return \%e_index;
}

sub e_port {

    # 实体端口映射方法 - 将实体表条目映射到接口表
    # 使用e_map()方法建立实体到接口的映射关系
    my $entity  = shift;
    my $partial = shift;

    # 获取实体别名映射标识符
    my $e_map = $entity->e_map($partial);

    my %e_port;

    # 遍历映射表，建立实体ID到接口ID的映射
    foreach my $e_id ( keys %$e_map ) {
        my $id = $e_id;
        $id =~ s/\.0$//;    # 移除末尾的.0

        my $iid = $e_map->{$e_id};
        $iid =~ s/.*\.//;    # 提取接口ID

        $e_port{$id} = $iid;
    }

    return \%e_port;
}

sub entity_derived_serial {

    # 实体派生序列号方法 - 从ENTITY-MIB中尝试确定设备序列号
    # 只考虑没有父实体的条目，或者类型为"chassis"的条目
    my $entity = shift;

    # 获取父实体和实体类别信息
    my $e_parent = $entity->e_parent() || {};
    my $e_class  = $entity->e_class()  || {};

    # 排序键以确保运行间结果一致
    foreach my $iid ( sort keys %$e_parent ) {
        my $parent = $e_parent->{$iid};
        my $class  = $e_class->{$iid} || '';

        # 只考虑没有父实体的条目，或者类型为"chassis"的条目的序列号
        if ( $parent eq '0' or $class eq 'chassis' ) {

            # 首先尝试从entPhysicalSerialNum获取序列号
            my $serial = $entity->e_serial($iid);
            if ( $serial && $serial->{$iid} ) {
                return $serial->{$iid};
            }
            else {
                # 如果序列号字段为空，尝试从描述中提取
                my $descr = $entity->e_descr($iid);
                if ( $descr and $descr->{$iid} =~ /serial#?:\s*([a-z0-9]+)/i )
                {
                    return $1;
                }
            }
        }
    }
    return;
}

sub entity_derived_os_ver {

    # 实体派生操作系统版本方法 - 从ENTITY-MIB中尝试确定设备OS版本
    # 只考虑没有父实体的条目，或者类型为"chassis"的条目
    my $entity = shift;

    # 获取父实体和实体类别信息
    my $e_parent = $entity->e_parent() || {};
    my $e_class  = $entity->e_class()  || {};

    # 排序键以确保运行间结果一致
    foreach my $iid ( sort keys %$e_parent ) {
        my $parent = $e_parent->{$iid};
        my $class  = $e_class->{$iid} || '';

        # 只考虑没有父实体的条目，或者类型为"chassis"的条目的软件版本
        if ( $parent eq '0' or $class eq 'chassis' ) {

            # 从entPhysicalSoftwareRev获取软件版本
            my $os_ver = $entity->e_swver($iid);
            if ( $os_ver && $os_ver->{$iid} ) {
                return $os_ver->{$iid};
            }
        }
    }
    return;
}

1;

__END__

=head1 NAME

SNMP::Info::Entity - SNMP Interface to data stored in F<ENTITY-MIB>. RFC 2737

=head1 AUTHOR

Max Baker

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $entity = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $entity->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

F<ENTITY-MIB> is used by Layer 2 devices from Brocade, Cisco, HP,
and more.

See RFC 2737 for full details.

Create or use a device subclass that inherit this class.  Do not use directly.

For debugging purposes you can call this class directly as you would
SNMP::Info

 my $entity = new SNMP::Info::Entity (...);

=head2 Inherited Classes

none.

=head2 Required MIBs

=over

=item F<ENTITY-MIB>

=back

=head1 GLOBALS

none.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=over

=item $entity->entity_derived_serial()

Tries to determine the device serial number from the F<ENTITY-MIB>. Only
considers serial numbers for entries without a parent, or if they are of type
chassis. Looks at C<entPhysicalSerialNum> and then C<entPhysicalDescr> for
serial number.

=item $entity->entity_derived_os_ver()

Tries to determine the device OS version from the F<ENTITY-MIB>. Only
considers serial numbers for entries without a parent, or if they are of type
chassis. Looks at C<entPhysicalSoftwareRev> for the version.

=back

=head2 Entity Table

=over

=item $entity->e_index()

Index

(C<entPhysicalIndex>)

=item $entity->e_alias()

Human entered, not usually used.

(C<entPhysicalAlias>)

=item $entity->e_class()

Stack, Module, Container, Port ...

(C<entPhysicalClass>)

=item $entity->e_descr()

Human Friendly

(C<entPhysicalClass>)

=item $entity->e_fwver()

(C<entPhysicalFirmwareRev>)

=item $entity->e_fru()

BOOLEAN. Is a Field Replaceable unit?

(C<entPhysicalFRU>)

=item $entity->e_hwver()

(C<entPhysicalHardwareRev>)

=item $entity->e_id()

This is human entered and not normally used.

(C<entPhysicalAssetID>)

=item $entity->e_map()

See MIB.

(C<entAliasMappingIdentifier>)

=item $entity->e_model()

Model Name of Entity.

(C<entPhysicalModelName>)

=item $entity->e_name()

More computer friendly name of entity.  Parse me.

(C<entPhysicalName>)

=item $entity->e_parent()

0 if root.

(C<entPhysicalContainedIn>)

=item $entity->e_port()

Maps Entity Table entries to the Interface Table (C<IfTable>) using
$entity->e_map()

=item $entity->e_pos()

The relative position among all entities sharing the same parent.

(C<entPhysicalParentRelPos>)

=item $entity->e_serial()

(C<entPhysicalSerialNum>)

=item $entity->e_swver()

(C<entPhysicalSoftwareRev>)

=item $entity->e_type()

This is an OID, which gets munged into the object name if the right
MIB is loaded.

(C<entPhysicalVendorType>)

=item $entity->e_vendor()

Vendor of Module.

(C<entPhysicalMfgName>)

=back

=cut
