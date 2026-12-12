// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'server_node.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NodeSummary {

/// Имя протокола как в Xray (`vless`, `hysteria`…).
 String get protocol; String get address; int get port; String? get network; String? get security;
/// Create a copy of NodeSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NodeSummaryCopyWith<NodeSummary> get copyWith => _$NodeSummaryCopyWithImpl<NodeSummary>(this as NodeSummary, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as NodeSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NodeSummary&&(identical(other.protocol, _this.protocol) || other.protocol == _this.protocol)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.port, _this.port) || other.port == _this.port)&&(identical(other.network, _this.network) || other.network == _this.network)&&(identical(other.security, _this.security) || other.security == _this.security));
}


@override
int get hashCode {
  final _this = this as NodeSummary;
  return Object.hash(runtimeType,_this.protocol,_this.address,_this.port,_this.network,_this.security);
}

@override
String toString() {
  final _this = this as NodeSummary;
  return 'NodeSummary(protocol: ${_this.protocol}, address: ${_this.address}, port: ${_this.port}, network: ${_this.network}, security: ${_this.security})';
}


}

/// @nodoc
abstract mixin class $NodeSummaryCopyWith<$Res>  {
  factory $NodeSummaryCopyWith(NodeSummary value, $Res Function(NodeSummary) _then) = _$NodeSummaryCopyWithImpl;
@useResult
$Res call({
 String protocol, String address, int port, String? network, String? security
});




}
/// @nodoc
class _$NodeSummaryCopyWithImpl<$Res>
    implements $NodeSummaryCopyWith<$Res> {
  _$NodeSummaryCopyWithImpl(this._self, this._then);

  final NodeSummary _self;
  final $Res Function(NodeSummary) _then;

/// Create a copy of NodeSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? protocol = null,Object? address = null,Object? port = null,Object? network = freezed,Object? security = freezed,}) {
  return _then(NodeSummary(
protocol: null == protocol ? _self.protocol : protocol // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,network: freezed == network ? _self.network : network // ignore: cast_nullable_to_non_nullable
as String?,security: freezed == security ? _self.security : security // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [NodeSummary].
extension NodeSummaryPatterns on NodeSummary {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NodeSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NodeSummary() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NodeSummary value)  $default,){
final _that = this;
switch (_that) {
case _NodeSummary():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NodeSummary value)?  $default,){
final _that = this;
switch (_that) {
case _NodeSummary() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String protocol,  String address,  int port,  String? network,  String? security)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NodeSummary() when $default != null:
return $default(_that.protocol,_that.address,_that.port,_that.network,_that.security);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String protocol,  String address,  int port,  String? network,  String? security)  $default,) {final _that = this;
switch (_that) {
case _NodeSummary():
return $default(_that.protocol,_that.address,_that.port,_that.network,_that.security);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String protocol,  String address,  int port,  String? network,  String? security)?  $default,) {final _that = this;
switch (_that) {
case _NodeSummary() when $default != null:
return $default(_that.protocol,_that.address,_that.port,_that.network,_that.security);case _:
  return null;

}
}

}

/// @nodoc


class _NodeSummary implements NodeSummary {
  const _NodeSummary({required this.protocol, required this.address, required this.port, this.network, this.security});
  

/// Имя протокола как в Xray (`vless`, `hysteria`…).
@override final  String protocol;
@override final  String address;
@override final  int port;
@override final  String? network;
@override final  String? security;

/// Create a copy of NodeSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NodeSummaryCopyWith<_NodeSummary> get copyWith => __$NodeSummaryCopyWithImpl<_NodeSummary>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NodeSummary&&(identical(other.protocol, protocol) || other.protocol == protocol)&&(identical(other.address, address) || other.address == address)&&(identical(other.port, port) || other.port == port)&&(identical(other.network, network) || other.network == network)&&(identical(other.security, security) || other.security == security));
}


@override
int get hashCode {
    return Object.hash(runtimeType,protocol,address,port,network,security);
}

@override
String toString() {
    return 'NodeSummary(protocol: $protocol, address: $address, port: $port, network: $network, security: $security)';
}


}

/// @nodoc
abstract mixin class _$NodeSummaryCopyWith<$Res> implements $NodeSummaryCopyWith<$Res> {
  factory _$NodeSummaryCopyWith(_NodeSummary value, $Res Function(_NodeSummary) _then) = __$NodeSummaryCopyWithImpl;
@override @useResult
$Res call({
 String protocol, String address, int port, String? network, String? security
});




}
/// @nodoc
class __$NodeSummaryCopyWithImpl<$Res>
    implements _$NodeSummaryCopyWith<$Res> {
  __$NodeSummaryCopyWithImpl(this._self, this._then);

  final _NodeSummary _self;
  final $Res Function(_NodeSummary) _then;

/// Create a copy of NodeSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? protocol = null,Object? address = null,Object? port = null,Object? network = freezed,Object? security = freezed,}) {
  return _then(_NodeSummary(
protocol: null == protocol ? _self.protocol : protocol // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,network: freezed == network ? _self.network : network // ignore: cast_nullable_to_non_nullable
as String?,security: freezed == security ? _self.security : security // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$ServerNode {

 String get name;/// Исходная ссылка — чтобы ничего не потерять. Содержит секреты!
 String get rawSource;
/// Create a copy of ServerNode
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ServerNodeCopyWith<ServerNode> get copyWith => _$ServerNodeCopyWithImpl<ServerNode>(this as ServerNode, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ServerNode;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ServerNode&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.rawSource, _this.rawSource) || other.rawSource == _this.rawSource));
}


@override
int get hashCode {
  final _this = this as ServerNode;
  return Object.hash(runtimeType,_this.name,_this.rawSource);
}

@override
String toString() {
  final _this = this as ServerNode;
  return 'ServerNode(name: ${_this.name}, rawSource: ${_this.rawSource})';
}


}

/// @nodoc
abstract mixin class $ServerNodeCopyWith<$Res>  {
  factory $ServerNodeCopyWith(ServerNode value, $Res Function(ServerNode) _then) = _$ServerNodeCopyWithImpl;
@useResult
$Res call({
 String name, String rawSource
});




}
/// @nodoc
class _$ServerNodeCopyWithImpl<$Res>
    implements $ServerNodeCopyWith<$Res> {
  _$ServerNodeCopyWithImpl(this._self, this._then);

  final ServerNode _self;
  final $Res Function(ServerNode) _then;

/// Create a copy of ServerNode
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? rawSource = null,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,rawSource: null == rawSource ? _self.rawSource : rawSource // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ServerNode].
extension ServerNodePatterns on ServerNode {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( LinkNode value)?  link,TResult Function( XrayJsonNode value)?  xrayJson,required TResult orElse(),}){
final _that = this;
switch (_that) {
case LinkNode() when link != null:
return link(_that);case XrayJsonNode() when xrayJson != null:
return xrayJson(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( LinkNode value)  link,required TResult Function( XrayJsonNode value)  xrayJson,}){
final _that = this;
switch (_that) {
case LinkNode():
return link(_that);case XrayJsonNode():
return xrayJson(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( LinkNode value)?  link,TResult? Function( XrayJsonNode value)?  xrayJson,}){
final _that = this;
switch (_that) {
case LinkNode() when link != null:
return link(_that);case XrayJsonNode() when xrayJson != null:
return xrayJson(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String name,  ProxyOutbound outbound,  String rawSource,  Map<String, String> extra,  List<NodeIssue> issues)?  link,TResult Function( String name,  Map<String, Object?> config,  Map<String, Object?> mainOutbound,  NodeSummary outboundSummary,  String rawSource)?  xrayJson,required TResult orElse(),}) {final _that = this;
switch (_that) {
case LinkNode() when link != null:
return link(_that.name,_that.outbound,_that.rawSource,_that.extra,_that.issues);case XrayJsonNode() when xrayJson != null:
return xrayJson(_that.name,_that.config,_that.mainOutbound,_that.outboundSummary,_that.rawSource);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String name,  ProxyOutbound outbound,  String rawSource,  Map<String, String> extra,  List<NodeIssue> issues)  link,required TResult Function( String name,  Map<String, Object?> config,  Map<String, Object?> mainOutbound,  NodeSummary outboundSummary,  String rawSource)  xrayJson,}) {final _that = this;
switch (_that) {
case LinkNode():
return link(_that.name,_that.outbound,_that.rawSource,_that.extra,_that.issues);case XrayJsonNode():
return xrayJson(_that.name,_that.config,_that.mainOutbound,_that.outboundSummary,_that.rawSource);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String name,  ProxyOutbound outbound,  String rawSource,  Map<String, String> extra,  List<NodeIssue> issues)?  link,TResult? Function( String name,  Map<String, Object?> config,  Map<String, Object?> mainOutbound,  NodeSummary outboundSummary,  String rawSource)?  xrayJson,}) {final _that = this;
switch (_that) {
case LinkNode() when link != null:
return link(_that.name,_that.outbound,_that.rawSource,_that.extra,_that.issues);case XrayJsonNode() when xrayJson != null:
return xrayJson(_that.name,_that.config,_that.mainOutbound,_that.outboundSummary,_that.rawSource);case _:
  return null;

}
}

}

/// @nodoc


class LinkNode extends ServerNode {
  const LinkNode({required this.name, required this.outbound, required this.rawSource,  Map<String, String> extra = const <String, String>{},  List<NodeIssue> issues = const <NodeIssue>[]}): _extra = extra,_issues = issues,super._();
  

@override final  String name;
 final  ProxyOutbound outbound;
/// Исходная ссылка — чтобы ничего не потерять. Содержит секреты!
@override final  String rawSource;
/// Неизвестные параметры ссылки: сохраняем и возвращаем при «поделиться».
 final  Map<String, String> _extra;
/// Неизвестные параметры ссылки: сохраняем и возвращаем при «поделиться».
@JsonKey() Map<String, String> get extra {
  if (_extra is EqualUnmodifiableMapView) return _extra;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_extra);
}

 final  List<NodeIssue> _issues;
@JsonKey() List<NodeIssue> get issues {
  if (_issues is EqualUnmodifiableListView) return _issues;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_issues);
}


/// Create a copy of ServerNode
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LinkNodeCopyWith<LinkNode> get copyWith => _$LinkNodeCopyWithImpl<LinkNode>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is LinkNode&&(identical(other.name, name) || other.name == name)&&(identical(other.outbound, outbound) || other.outbound == outbound)&&(identical(other.rawSource, rawSource) || other.rawSource == rawSource)&&const DeepCollectionEquality().equals(other.extra, _extra)&&const DeepCollectionEquality().equals(other.issues, _issues));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,outbound,rawSource,const DeepCollectionEquality().hash(_extra),const DeepCollectionEquality().hash(_issues));
}

@override
String toString() {
    return 'ServerNode.link(name: $name, outbound: $outbound, rawSource: $rawSource, extra: $extra, issues: $issues)';
}


}

/// @nodoc
abstract mixin class $LinkNodeCopyWith<$Res> implements $ServerNodeCopyWith<$Res> {
  factory $LinkNodeCopyWith(LinkNode value, $Res Function(LinkNode) _then) = _$LinkNodeCopyWithImpl;
@override @useResult
$Res call({
 String name, ProxyOutbound outbound, String rawSource, Map<String, String> extra, List<NodeIssue> issues
});


$ProxyOutboundCopyWith<$Res> get outbound;

}
/// @nodoc
class _$LinkNodeCopyWithImpl<$Res>
    implements $LinkNodeCopyWith<$Res> {
  _$LinkNodeCopyWithImpl(this._self, this._then);

  final LinkNode _self;
  final $Res Function(LinkNode) _then;

/// Create a copy of ServerNode
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? outbound = null,Object? rawSource = null,Object? extra = null,Object? issues = null,}) {
  return _then(LinkNode(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,outbound: null == outbound ? _self.outbound : outbound // ignore: cast_nullable_to_non_nullable
as ProxyOutbound,rawSource: null == rawSource ? _self.rawSource : rawSource // ignore: cast_nullable_to_non_nullable
as String,extra: null == extra ? _self._extra : extra // ignore: cast_nullable_to_non_nullable
as Map<String, String>,issues: null == issues ? _self._issues : issues // ignore: cast_nullable_to_non_nullable
as List<NodeIssue>,
  ));
}

/// Create a copy of ServerNode
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProxyOutboundCopyWith<$Res> get outbound {
  
  return $ProxyOutboundCopyWith<$Res>(_self.outbound, (value) {
    return _then(_self.copyWith(outbound: value));
  });
}
}

/// @nodoc


class XrayJsonNode extends ServerNode {
  const XrayJsonNode({required this.name, required  Map<String, Object?> config, required  Map<String, Object?> mainOutbound, required this.outboundSummary, required this.rawSource}): _config = config,_mainOutbound = mainOutbound,super._();
  

@override final  String name;
/// Конфиг целиком: outbounds, routing, dns… (inbounds заменим своими).
 final  Map<String, Object?> _config;
/// Конфиг целиком: outbounds, routing, dns… (inbounds заменим своими).
 Map<String, Object?> get config {
  if (_config is EqualUnmodifiableMapView) return _config;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_config);
}

/// Главный исходящий узел конфига (тег `proxy` или первый «настоящий»).
 final  Map<String, Object?> _mainOutbound;
/// Главный исходящий узел конфига (тег `proxy` или первый «настоящий»).
 Map<String, Object?> get mainOutbound {
  if (_mainOutbound is EqualUnmodifiableMapView) return _mainOutbound;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_mainOutbound);
}

 final  NodeSummary outboundSummary;
@override final  String rawSource;

/// Create a copy of ServerNode
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$XrayJsonNodeCopyWith<XrayJsonNode> get copyWith => _$XrayJsonNodeCopyWithImpl<XrayJsonNode>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is XrayJsonNode&&(identical(other.name, name) || other.name == name)&&const DeepCollectionEquality().equals(other.config, _config)&&const DeepCollectionEquality().equals(other.mainOutbound, _mainOutbound)&&(identical(other.outboundSummary, outboundSummary) || other.outboundSummary == outboundSummary)&&(identical(other.rawSource, rawSource) || other.rawSource == rawSource));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,const DeepCollectionEquality().hash(_config),const DeepCollectionEquality().hash(_mainOutbound),outboundSummary,rawSource);
}

@override
String toString() {
    return 'ServerNode.xrayJson(name: $name, config: $config, mainOutbound: $mainOutbound, outboundSummary: $outboundSummary, rawSource: $rawSource)';
}


}

/// @nodoc
abstract mixin class $XrayJsonNodeCopyWith<$Res> implements $ServerNodeCopyWith<$Res> {
  factory $XrayJsonNodeCopyWith(XrayJsonNode value, $Res Function(XrayJsonNode) _then) = _$XrayJsonNodeCopyWithImpl;
@override @useResult
$Res call({
 String name, Map<String, Object?> config, Map<String, Object?> mainOutbound, NodeSummary outboundSummary, String rawSource
});


$NodeSummaryCopyWith<$Res> get outboundSummary;

}
/// @nodoc
class _$XrayJsonNodeCopyWithImpl<$Res>
    implements $XrayJsonNodeCopyWith<$Res> {
  _$XrayJsonNodeCopyWithImpl(this._self, this._then);

  final XrayJsonNode _self;
  final $Res Function(XrayJsonNode) _then;

/// Create a copy of ServerNode
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? config = null,Object? mainOutbound = null,Object? outboundSummary = null,Object? rawSource = null,}) {
  return _then(XrayJsonNode(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,config: null == config ? _self._config : config // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,mainOutbound: null == mainOutbound ? _self._mainOutbound : mainOutbound // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,outboundSummary: null == outboundSummary ? _self.outboundSummary : outboundSummary // ignore: cast_nullable_to_non_nullable
as NodeSummary,rawSource: null == rawSource ? _self.rawSource : rawSource // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of ServerNode
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NodeSummaryCopyWith<$Res> get outboundSummary {
  
  return $NodeSummaryCopyWith<$Res>(_self.outboundSummary, (value) {
    return _then(_self.copyWith(outboundSummary: value));
  });
}
}

// dart format on
