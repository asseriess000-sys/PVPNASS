// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'proxy_outbound.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SecurityOptions {

 SecurityType get type;/// SNI — имя сайта, которое видно в начале TLS-соединения.
 String? get serverName;/// Отпечаток браузера uTLS (`chrome`, `firefox`…): под кого «маскируемся».
 String? get fingerprint; List<String> get alpn;/// Ссылка просит «не проверять сертификат». В Xray 26.11.9 поле
/// `allowInsecure` УДАЛЕНО (ядро падает с ошибкой), поэтому в конфиг его
/// не пишем, а храним только чтобы показать предупреждение и не потерять
/// при «поделиться».
 bool get allowInsecure;/// Замена allowInsecure: SHA-256 сертификата сервера (в ссылках `pcs`).
 String? get pinnedPeerCertSha256;/// Проверять сертификат по этому имени вместо SNI (в ссылках `vcn`).
 String? get verifyPeerCertByName;/// ECH — шифрование имени сайта (в ссылках `ech`).
 String? get echConfigList;/// Публичный ключ сервера (`pbk`).
 String? get publicKey;/// Короткий ID (`sid`).
 String? get shortId;/// Путь «паука» (`spx`).
 String? get spiderX;/// Пост-квантовая проверка ML-DSA-65 (`pqv`).
 String? get mldsa65Verify;
/// Create a copy of SecurityOptions
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SecurityOptionsCopyWith<SecurityOptions> get copyWith => _$SecurityOptionsCopyWithImpl<SecurityOptions>(this as SecurityOptions, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SecurityOptions;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SecurityOptions&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.serverName, _this.serverName) || other.serverName == _this.serverName)&&(identical(other.fingerprint, _this.fingerprint) || other.fingerprint == _this.fingerprint)&&const DeepCollectionEquality().equals(other.alpn, _this.alpn)&&(identical(other.allowInsecure, _this.allowInsecure) || other.allowInsecure == _this.allowInsecure)&&(identical(other.pinnedPeerCertSha256, _this.pinnedPeerCertSha256) || other.pinnedPeerCertSha256 == _this.pinnedPeerCertSha256)&&(identical(other.verifyPeerCertByName, _this.verifyPeerCertByName) || other.verifyPeerCertByName == _this.verifyPeerCertByName)&&(identical(other.echConfigList, _this.echConfigList) || other.echConfigList == _this.echConfigList)&&(identical(other.publicKey, _this.publicKey) || other.publicKey == _this.publicKey)&&(identical(other.shortId, _this.shortId) || other.shortId == _this.shortId)&&(identical(other.spiderX, _this.spiderX) || other.spiderX == _this.spiderX)&&(identical(other.mldsa65Verify, _this.mldsa65Verify) || other.mldsa65Verify == _this.mldsa65Verify));
}


@override
int get hashCode {
  final _this = this as SecurityOptions;
  return Object.hash(runtimeType,_this.type,_this.serverName,_this.fingerprint,const DeepCollectionEquality().hash(_this.alpn),_this.allowInsecure,_this.pinnedPeerCertSha256,_this.verifyPeerCertByName,_this.echConfigList,_this.publicKey,_this.shortId,_this.spiderX,_this.mldsa65Verify);
}

@override
String toString() {
  final _this = this as SecurityOptions;
  return 'SecurityOptions(type: ${_this.type}, serverName: ${_this.serverName}, fingerprint: ${_this.fingerprint}, alpn: ${_this.alpn}, allowInsecure: ${_this.allowInsecure}, pinnedPeerCertSha256: ${_this.pinnedPeerCertSha256}, verifyPeerCertByName: ${_this.verifyPeerCertByName}, echConfigList: ${_this.echConfigList}, publicKey: ${_this.publicKey}, shortId: ${_this.shortId}, spiderX: ${_this.spiderX}, mldsa65Verify: ${_this.mldsa65Verify})';
}


}

/// @nodoc
abstract mixin class $SecurityOptionsCopyWith<$Res>  {
  factory $SecurityOptionsCopyWith(SecurityOptions value, $Res Function(SecurityOptions) _then) = _$SecurityOptionsCopyWithImpl;
@useResult
$Res call({
 SecurityType type, String? serverName, String? fingerprint, List<String> alpn, bool allowInsecure, String? pinnedPeerCertSha256, String? verifyPeerCertByName, String? echConfigList, String? publicKey, String? shortId, String? spiderX, String? mldsa65Verify
});




}
/// @nodoc
class _$SecurityOptionsCopyWithImpl<$Res>
    implements $SecurityOptionsCopyWith<$Res> {
  _$SecurityOptionsCopyWithImpl(this._self, this._then);

  final SecurityOptions _self;
  final $Res Function(SecurityOptions) _then;

/// Create a copy of SecurityOptions
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = null,Object? serverName = freezed,Object? fingerprint = freezed,Object? alpn = null,Object? allowInsecure = null,Object? pinnedPeerCertSha256 = freezed,Object? verifyPeerCertByName = freezed,Object? echConfigList = freezed,Object? publicKey = freezed,Object? shortId = freezed,Object? spiderX = freezed,Object? mldsa65Verify = freezed,}) {
  return _then(SecurityOptions(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as SecurityType,serverName: freezed == serverName ? _self.serverName : serverName // ignore: cast_nullable_to_non_nullable
as String?,fingerprint: freezed == fingerprint ? _self.fingerprint : fingerprint // ignore: cast_nullable_to_non_nullable
as String?,alpn: null == alpn ? _self.alpn : alpn // ignore: cast_nullable_to_non_nullable
as List<String>,allowInsecure: null == allowInsecure ? _self.allowInsecure : allowInsecure // ignore: cast_nullable_to_non_nullable
as bool,pinnedPeerCertSha256: freezed == pinnedPeerCertSha256 ? _self.pinnedPeerCertSha256 : pinnedPeerCertSha256 // ignore: cast_nullable_to_non_nullable
as String?,verifyPeerCertByName: freezed == verifyPeerCertByName ? _self.verifyPeerCertByName : verifyPeerCertByName // ignore: cast_nullable_to_non_nullable
as String?,echConfigList: freezed == echConfigList ? _self.echConfigList : echConfigList // ignore: cast_nullable_to_non_nullable
as String?,publicKey: freezed == publicKey ? _self.publicKey : publicKey // ignore: cast_nullable_to_non_nullable
as String?,shortId: freezed == shortId ? _self.shortId : shortId // ignore: cast_nullable_to_non_nullable
as String?,spiderX: freezed == spiderX ? _self.spiderX : spiderX // ignore: cast_nullable_to_non_nullable
as String?,mldsa65Verify: freezed == mldsa65Verify ? _self.mldsa65Verify : mldsa65Verify // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SecurityOptions].
extension SecurityOptionsPatterns on SecurityOptions {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SecurityOptions value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SecurityOptions() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SecurityOptions value)  $default,){
final _that = this;
switch (_that) {
case _SecurityOptions():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SecurityOptions value)?  $default,){
final _that = this;
switch (_that) {
case _SecurityOptions() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SecurityType type,  String? serverName,  String? fingerprint,  List<String> alpn,  bool allowInsecure,  String? pinnedPeerCertSha256,  String? verifyPeerCertByName,  String? echConfigList,  String? publicKey,  String? shortId,  String? spiderX,  String? mldsa65Verify)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SecurityOptions() when $default != null:
return $default(_that.type,_that.serverName,_that.fingerprint,_that.alpn,_that.allowInsecure,_that.pinnedPeerCertSha256,_that.verifyPeerCertByName,_that.echConfigList,_that.publicKey,_that.shortId,_that.spiderX,_that.mldsa65Verify);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SecurityType type,  String? serverName,  String? fingerprint,  List<String> alpn,  bool allowInsecure,  String? pinnedPeerCertSha256,  String? verifyPeerCertByName,  String? echConfigList,  String? publicKey,  String? shortId,  String? spiderX,  String? mldsa65Verify)  $default,) {final _that = this;
switch (_that) {
case _SecurityOptions():
return $default(_that.type,_that.serverName,_that.fingerprint,_that.alpn,_that.allowInsecure,_that.pinnedPeerCertSha256,_that.verifyPeerCertByName,_that.echConfigList,_that.publicKey,_that.shortId,_that.spiderX,_that.mldsa65Verify);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SecurityType type,  String? serverName,  String? fingerprint,  List<String> alpn,  bool allowInsecure,  String? pinnedPeerCertSha256,  String? verifyPeerCertByName,  String? echConfigList,  String? publicKey,  String? shortId,  String? spiderX,  String? mldsa65Verify)?  $default,) {final _that = this;
switch (_that) {
case _SecurityOptions() when $default != null:
return $default(_that.type,_that.serverName,_that.fingerprint,_that.alpn,_that.allowInsecure,_that.pinnedPeerCertSha256,_that.verifyPeerCertByName,_that.echConfigList,_that.publicKey,_that.shortId,_that.spiderX,_that.mldsa65Verify);case _:
  return null;

}
}

}

/// @nodoc


class _SecurityOptions implements SecurityOptions {
  const _SecurityOptions({this.type = SecurityType.none, this.serverName, this.fingerprint,  List<String> alpn = const <String>[], this.allowInsecure = false, this.pinnedPeerCertSha256, this.verifyPeerCertByName, this.echConfigList, this.publicKey, this.shortId, this.spiderX, this.mldsa65Verify}): _alpn = alpn;
  

@override@JsonKey() final  SecurityType type;
/// SNI — имя сайта, которое видно в начале TLS-соединения.
@override final  String? serverName;
/// Отпечаток браузера uTLS (`chrome`, `firefox`…): под кого «маскируемся».
@override final  String? fingerprint;
 final  List<String> _alpn;
@override@JsonKey() List<String> get alpn {
  if (_alpn is EqualUnmodifiableListView) return _alpn;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_alpn);
}

/// Ссылка просит «не проверять сертификат». В Xray 26.11.9 поле
/// `allowInsecure` УДАЛЕНО (ядро падает с ошибкой), поэтому в конфиг его
/// не пишем, а храним только чтобы показать предупреждение и не потерять
/// при «поделиться».
@override@JsonKey() final  bool allowInsecure;
/// Замена allowInsecure: SHA-256 сертификата сервера (в ссылках `pcs`).
@override final  String? pinnedPeerCertSha256;
/// Проверять сертификат по этому имени вместо SNI (в ссылках `vcn`).
@override final  String? verifyPeerCertByName;
/// ECH — шифрование имени сайта (в ссылках `ech`).
@override final  String? echConfigList;
/// Публичный ключ сервера (`pbk`).
@override final  String? publicKey;
/// Короткий ID (`sid`).
@override final  String? shortId;
/// Путь «паука» (`spx`).
@override final  String? spiderX;
/// Пост-квантовая проверка ML-DSA-65 (`pqv`).
@override final  String? mldsa65Verify;

/// Create a copy of SecurityOptions
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SecurityOptionsCopyWith<_SecurityOptions> get copyWith => __$SecurityOptionsCopyWithImpl<_SecurityOptions>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SecurityOptions&&(identical(other.type, type) || other.type == type)&&(identical(other.serverName, serverName) || other.serverName == serverName)&&(identical(other.fingerprint, fingerprint) || other.fingerprint == fingerprint)&&const DeepCollectionEquality().equals(other.alpn, _alpn)&&(identical(other.allowInsecure, allowInsecure) || other.allowInsecure == allowInsecure)&&(identical(other.pinnedPeerCertSha256, pinnedPeerCertSha256) || other.pinnedPeerCertSha256 == pinnedPeerCertSha256)&&(identical(other.verifyPeerCertByName, verifyPeerCertByName) || other.verifyPeerCertByName == verifyPeerCertByName)&&(identical(other.echConfigList, echConfigList) || other.echConfigList == echConfigList)&&(identical(other.publicKey, publicKey) || other.publicKey == publicKey)&&(identical(other.shortId, shortId) || other.shortId == shortId)&&(identical(other.spiderX, spiderX) || other.spiderX == spiderX)&&(identical(other.mldsa65Verify, mldsa65Verify) || other.mldsa65Verify == mldsa65Verify));
}


@override
int get hashCode {
    return Object.hash(runtimeType,type,serverName,fingerprint,const DeepCollectionEquality().hash(_alpn),allowInsecure,pinnedPeerCertSha256,verifyPeerCertByName,echConfigList,publicKey,shortId,spiderX,mldsa65Verify);
}

@override
String toString() {
    return 'SecurityOptions(type: $type, serverName: $serverName, fingerprint: $fingerprint, alpn: $alpn, allowInsecure: $allowInsecure, pinnedPeerCertSha256: $pinnedPeerCertSha256, verifyPeerCertByName: $verifyPeerCertByName, echConfigList: $echConfigList, publicKey: $publicKey, shortId: $shortId, spiderX: $spiderX, mldsa65Verify: $mldsa65Verify)';
}


}

/// @nodoc
abstract mixin class _$SecurityOptionsCopyWith<$Res> implements $SecurityOptionsCopyWith<$Res> {
  factory _$SecurityOptionsCopyWith(_SecurityOptions value, $Res Function(_SecurityOptions) _then) = __$SecurityOptionsCopyWithImpl;
@override @useResult
$Res call({
 SecurityType type, String? serverName, String? fingerprint, List<String> alpn, bool allowInsecure, String? pinnedPeerCertSha256, String? verifyPeerCertByName, String? echConfigList, String? publicKey, String? shortId, String? spiderX, String? mldsa65Verify
});




}
/// @nodoc
class __$SecurityOptionsCopyWithImpl<$Res>
    implements _$SecurityOptionsCopyWith<$Res> {
  __$SecurityOptionsCopyWithImpl(this._self, this._then);

  final _SecurityOptions _self;
  final $Res Function(_SecurityOptions) _then;

/// Create a copy of SecurityOptions
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = null,Object? serverName = freezed,Object? fingerprint = freezed,Object? alpn = null,Object? allowInsecure = null,Object? pinnedPeerCertSha256 = freezed,Object? verifyPeerCertByName = freezed,Object? echConfigList = freezed,Object? publicKey = freezed,Object? shortId = freezed,Object? spiderX = freezed,Object? mldsa65Verify = freezed,}) {
  return _then(_SecurityOptions(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as SecurityType,serverName: freezed == serverName ? _self.serverName : serverName // ignore: cast_nullable_to_non_nullable
as String?,fingerprint: freezed == fingerprint ? _self.fingerprint : fingerprint // ignore: cast_nullable_to_non_nullable
as String?,alpn: null == alpn ? _self._alpn : alpn // ignore: cast_nullable_to_non_nullable
as List<String>,allowInsecure: null == allowInsecure ? _self.allowInsecure : allowInsecure // ignore: cast_nullable_to_non_nullable
as bool,pinnedPeerCertSha256: freezed == pinnedPeerCertSha256 ? _self.pinnedPeerCertSha256 : pinnedPeerCertSha256 // ignore: cast_nullable_to_non_nullable
as String?,verifyPeerCertByName: freezed == verifyPeerCertByName ? _self.verifyPeerCertByName : verifyPeerCertByName // ignore: cast_nullable_to_non_nullable
as String?,echConfigList: freezed == echConfigList ? _self.echConfigList : echConfigList // ignore: cast_nullable_to_non_nullable
as String?,publicKey: freezed == publicKey ? _self.publicKey : publicKey // ignore: cast_nullable_to_non_nullable
as String?,shortId: freezed == shortId ? _self.shortId : shortId // ignore: cast_nullable_to_non_nullable
as String?,spiderX: freezed == spiderX ? _self.spiderX : spiderX // ignore: cast_nullable_to_non_nullable
as String?,mldsa65Verify: freezed == mldsa65Verify ? _self.mldsa65Verify : mldsa65Verify // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$StreamSettings {

 TransportType get network; SecurityOptions get security;/// Host-заголовок (ws/httpupgrade/xhttp, RAW+http-маскировка).
 String? get host;/// Путь (ws/httpupgrade/xhttp, RAW+http). Для ws может содержать `?ed=2560`.
 String? get path;/// gRPC: имя сервиса.
 String? get serviceName;/// gRPC: `:authority`.
 String? get authority;/// gRPC: `gun`/`multi`; XHTTP: `auto`/`packet-up`/`stream-up`/`stream-one`.
 String? get mode;/// RAW: `none`/`http`; mKCP: `none`/`srtp`/`utp`/`wechat-video`/`dtls`/`wireguard`/`dns`.
 String? get headerType;/// mKCP: пароль обфускации.
 String? get seed;/// WebSocket: период «пинга» в секундах (Remnawave отдаёт `heartbeatPeriod`).
 int? get heartbeatPeriod;/// Дополнительные заголовки начального запроса WebSocket.
 WebSocketHeaders? get wsHeaders;/// XHTTP: дополнительные настройки (параметр `extra` — JSON).
 Map<String, Object?>? get xhttpExtra;/// `streamSettings.finalmask` как есть (параметр `fm` — JSON).
 Map<String, Object?>? get finalmask;
/// Create a copy of StreamSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StreamSettingsCopyWith<StreamSettings> get copyWith => _$StreamSettingsCopyWithImpl<StreamSettings>(this as StreamSettings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StreamSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StreamSettings&&(identical(other.network, _this.network) || other.network == _this.network)&&(identical(other.security, _this.security) || other.security == _this.security)&&(identical(other.host, _this.host) || other.host == _this.host)&&(identical(other.path, _this.path) || other.path == _this.path)&&(identical(other.serviceName, _this.serviceName) || other.serviceName == _this.serviceName)&&(identical(other.authority, _this.authority) || other.authority == _this.authority)&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.headerType, _this.headerType) || other.headerType == _this.headerType)&&(identical(other.seed, _this.seed) || other.seed == _this.seed)&&(identical(other.heartbeatPeriod, _this.heartbeatPeriod) || other.heartbeatPeriod == _this.heartbeatPeriod)&&(identical(other.wsHeaders, _this.wsHeaders) || other.wsHeaders == _this.wsHeaders)&&const DeepCollectionEquality().equals(other.xhttpExtra, _this.xhttpExtra)&&const DeepCollectionEquality().equals(other.finalmask, _this.finalmask));
}


@override
int get hashCode {
  final _this = this as StreamSettings;
  return Object.hash(runtimeType,_this.network,_this.security,_this.host,_this.path,_this.serviceName,_this.authority,_this.mode,_this.headerType,_this.seed,_this.heartbeatPeriod,_this.wsHeaders,const DeepCollectionEquality().hash(_this.xhttpExtra),const DeepCollectionEquality().hash(_this.finalmask));
}

@override
String toString() {
  final _this = this as StreamSettings;
  return 'StreamSettings(network: ${_this.network}, security: ${_this.security}, host: ${_this.host}, path: ${_this.path}, serviceName: ${_this.serviceName}, authority: ${_this.authority}, mode: ${_this.mode}, headerType: ${_this.headerType}, seed: ${_this.seed}, heartbeatPeriod: ${_this.heartbeatPeriod}, wsHeaders: ${_this.wsHeaders}, xhttpExtra: ${_this.xhttpExtra}, finalmask: ${_this.finalmask})';
}


}

/// @nodoc
abstract mixin class $StreamSettingsCopyWith<$Res>  {
  factory $StreamSettingsCopyWith(StreamSettings value, $Res Function(StreamSettings) _then) = _$StreamSettingsCopyWithImpl;
@useResult
$Res call({
 TransportType network, SecurityOptions security, String? host, String? path, String? serviceName, String? authority, String? mode, String? headerType, String? seed, int? heartbeatPeriod, WebSocketHeaders? wsHeaders, Map<String, Object?>? xhttpExtra, Map<String, Object?>? finalmask
});


$SecurityOptionsCopyWith<$Res> get security;

}
/// @nodoc
class _$StreamSettingsCopyWithImpl<$Res>
    implements $StreamSettingsCopyWith<$Res> {
  _$StreamSettingsCopyWithImpl(this._self, this._then);

  final StreamSettings _self;
  final $Res Function(StreamSettings) _then;

/// Create a copy of StreamSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? network = null,Object? security = null,Object? host = freezed,Object? path = freezed,Object? serviceName = freezed,Object? authority = freezed,Object? mode = freezed,Object? headerType = freezed,Object? seed = freezed,Object? heartbeatPeriod = freezed,Object? wsHeaders = freezed,Object? xhttpExtra = freezed,Object? finalmask = freezed,}) {
  return _then(StreamSettings(
network: null == network ? _self.network : network // ignore: cast_nullable_to_non_nullable
as TransportType,security: null == security ? _self.security : security // ignore: cast_nullable_to_non_nullable
as SecurityOptions,host: freezed == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String?,path: freezed == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String?,serviceName: freezed == serviceName ? _self.serviceName : serviceName // ignore: cast_nullable_to_non_nullable
as String?,authority: freezed == authority ? _self.authority : authority // ignore: cast_nullable_to_non_nullable
as String?,mode: freezed == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as String?,headerType: freezed == headerType ? _self.headerType : headerType // ignore: cast_nullable_to_non_nullable
as String?,seed: freezed == seed ? _self.seed : seed // ignore: cast_nullable_to_non_nullable
as String?,heartbeatPeriod: freezed == heartbeatPeriod ? _self.heartbeatPeriod : heartbeatPeriod // ignore: cast_nullable_to_non_nullable
as int?,wsHeaders: freezed == wsHeaders ? _self.wsHeaders : wsHeaders // ignore: cast_nullable_to_non_nullable
as WebSocketHeaders?,xhttpExtra: freezed == xhttpExtra ? _self.xhttpExtra : xhttpExtra // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,finalmask: freezed == finalmask ? _self.finalmask : finalmask // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,
  ));
}
/// Create a copy of StreamSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SecurityOptionsCopyWith<$Res> get security {
  
  return $SecurityOptionsCopyWith<$Res>(_self.security, (value) {
    return _then(_self.copyWith(security: value));
  });
}
}


/// Adds pattern-matching-related methods to [StreamSettings].
extension StreamSettingsPatterns on StreamSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StreamSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StreamSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StreamSettings value)  $default,){
final _that = this;
switch (_that) {
case _StreamSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StreamSettings value)?  $default,){
final _that = this;
switch (_that) {
case _StreamSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TransportType network,  SecurityOptions security,  String? host,  String? path,  String? serviceName,  String? authority,  String? mode,  String? headerType,  String? seed,  int? heartbeatPeriod,  WebSocketHeaders? wsHeaders,  Map<String, Object?>? xhttpExtra,  Map<String, Object?>? finalmask)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StreamSettings() when $default != null:
return $default(_that.network,_that.security,_that.host,_that.path,_that.serviceName,_that.authority,_that.mode,_that.headerType,_that.seed,_that.heartbeatPeriod,_that.wsHeaders,_that.xhttpExtra,_that.finalmask);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TransportType network,  SecurityOptions security,  String? host,  String? path,  String? serviceName,  String? authority,  String? mode,  String? headerType,  String? seed,  int? heartbeatPeriod,  WebSocketHeaders? wsHeaders,  Map<String, Object?>? xhttpExtra,  Map<String, Object?>? finalmask)  $default,) {final _that = this;
switch (_that) {
case _StreamSettings():
return $default(_that.network,_that.security,_that.host,_that.path,_that.serviceName,_that.authority,_that.mode,_that.headerType,_that.seed,_that.heartbeatPeriod,_that.wsHeaders,_that.xhttpExtra,_that.finalmask);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TransportType network,  SecurityOptions security,  String? host,  String? path,  String? serviceName,  String? authority,  String? mode,  String? headerType,  String? seed,  int? heartbeatPeriod,  WebSocketHeaders? wsHeaders,  Map<String, Object?>? xhttpExtra,  Map<String, Object?>? finalmask)?  $default,) {final _that = this;
switch (_that) {
case _StreamSettings() when $default != null:
return $default(_that.network,_that.security,_that.host,_that.path,_that.serviceName,_that.authority,_that.mode,_that.headerType,_that.seed,_that.heartbeatPeriod,_that.wsHeaders,_that.xhttpExtra,_that.finalmask);case _:
  return null;

}
}

}

/// @nodoc


class _StreamSettings implements StreamSettings {
  const _StreamSettings({this.network = TransportType.raw, this.security = const SecurityOptions(), this.host, this.path, this.serviceName, this.authority, this.mode, this.headerType, this.seed, this.heartbeatPeriod, this.wsHeaders,  Map<String, Object?>? xhttpExtra,  Map<String, Object?>? finalmask}): _xhttpExtra = xhttpExtra,_finalmask = finalmask;
  

@override@JsonKey() final  TransportType network;
@override@JsonKey() final  SecurityOptions security;
/// Host-заголовок (ws/httpupgrade/xhttp, RAW+http-маскировка).
@override final  String? host;
/// Путь (ws/httpupgrade/xhttp, RAW+http). Для ws может содержать `?ed=2560`.
@override final  String? path;
/// gRPC: имя сервиса.
@override final  String? serviceName;
/// gRPC: `:authority`.
@override final  String? authority;
/// gRPC: `gun`/`multi`; XHTTP: `auto`/`packet-up`/`stream-up`/`stream-one`.
@override final  String? mode;
/// RAW: `none`/`http`; mKCP: `none`/`srtp`/`utp`/`wechat-video`/`dtls`/`wireguard`/`dns`.
@override final  String? headerType;
/// mKCP: пароль обфускации.
@override final  String? seed;
/// WebSocket: период «пинга» в секундах (Remnawave отдаёт `heartbeatPeriod`).
@override final  int? heartbeatPeriod;
/// Дополнительные заголовки начального запроса WebSocket.
@override final  WebSocketHeaders? wsHeaders;
/// XHTTP: дополнительные настройки (параметр `extra` — JSON).
 final  Map<String, Object?>? _xhttpExtra;
/// XHTTP: дополнительные настройки (параметр `extra` — JSON).
@override Map<String, Object?>? get xhttpExtra {
  final value = _xhttpExtra;
  if (value == null) return null;
  if (_xhttpExtra is EqualUnmodifiableMapView) return _xhttpExtra;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// `streamSettings.finalmask` как есть (параметр `fm` — JSON).
 final  Map<String, Object?>? _finalmask;
/// `streamSettings.finalmask` как есть (параметр `fm` — JSON).
@override Map<String, Object?>? get finalmask {
  final value = _finalmask;
  if (value == null) return null;
  if (_finalmask is EqualUnmodifiableMapView) return _finalmask;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of StreamSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StreamSettingsCopyWith<_StreamSettings> get copyWith => __$StreamSettingsCopyWithImpl<_StreamSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StreamSettings&&(identical(other.network, network) || other.network == network)&&(identical(other.security, security) || other.security == security)&&(identical(other.host, host) || other.host == host)&&(identical(other.path, path) || other.path == path)&&(identical(other.serviceName, serviceName) || other.serviceName == serviceName)&&(identical(other.authority, authority) || other.authority == authority)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.headerType, headerType) || other.headerType == headerType)&&(identical(other.seed, seed) || other.seed == seed)&&(identical(other.heartbeatPeriod, heartbeatPeriod) || other.heartbeatPeriod == heartbeatPeriod)&&(identical(other.wsHeaders, wsHeaders) || other.wsHeaders == wsHeaders)&&const DeepCollectionEquality().equals(other.xhttpExtra, _xhttpExtra)&&const DeepCollectionEquality().equals(other.finalmask, _finalmask));
}


@override
int get hashCode {
    return Object.hash(runtimeType,network,security,host,path,serviceName,authority,mode,headerType,seed,heartbeatPeriod,wsHeaders,const DeepCollectionEquality().hash(_xhttpExtra),const DeepCollectionEquality().hash(_finalmask));
}

@override
String toString() {
    return 'StreamSettings(network: $network, security: $security, host: $host, path: $path, serviceName: $serviceName, authority: $authority, mode: $mode, headerType: $headerType, seed: $seed, heartbeatPeriod: $heartbeatPeriod, wsHeaders: $wsHeaders, xhttpExtra: $xhttpExtra, finalmask: $finalmask)';
}


}

/// @nodoc
abstract mixin class _$StreamSettingsCopyWith<$Res> implements $StreamSettingsCopyWith<$Res> {
  factory _$StreamSettingsCopyWith(_StreamSettings value, $Res Function(_StreamSettings) _then) = __$StreamSettingsCopyWithImpl;
@override @useResult
$Res call({
 TransportType network, SecurityOptions security, String? host, String? path, String? serviceName, String? authority, String? mode, String? headerType, String? seed, int? heartbeatPeriod, WebSocketHeaders? wsHeaders, Map<String, Object?>? xhttpExtra, Map<String, Object?>? finalmask
});


@override $SecurityOptionsCopyWith<$Res> get security;

}
/// @nodoc
class __$StreamSettingsCopyWithImpl<$Res>
    implements _$StreamSettingsCopyWith<$Res> {
  __$StreamSettingsCopyWithImpl(this._self, this._then);

  final _StreamSettings _self;
  final $Res Function(_StreamSettings) _then;

/// Create a copy of StreamSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? network = null,Object? security = null,Object? host = freezed,Object? path = freezed,Object? serviceName = freezed,Object? authority = freezed,Object? mode = freezed,Object? headerType = freezed,Object? seed = freezed,Object? heartbeatPeriod = freezed,Object? wsHeaders = freezed,Object? xhttpExtra = freezed,Object? finalmask = freezed,}) {
  return _then(_StreamSettings(
network: null == network ? _self.network : network // ignore: cast_nullable_to_non_nullable
as TransportType,security: null == security ? _self.security : security // ignore: cast_nullable_to_non_nullable
as SecurityOptions,host: freezed == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String?,path: freezed == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String?,serviceName: freezed == serviceName ? _self.serviceName : serviceName // ignore: cast_nullable_to_non_nullable
as String?,authority: freezed == authority ? _self.authority : authority // ignore: cast_nullable_to_non_nullable
as String?,mode: freezed == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as String?,headerType: freezed == headerType ? _self.headerType : headerType // ignore: cast_nullable_to_non_nullable
as String?,seed: freezed == seed ? _self.seed : seed // ignore: cast_nullable_to_non_nullable
as String?,heartbeatPeriod: freezed == heartbeatPeriod ? _self.heartbeatPeriod : heartbeatPeriod // ignore: cast_nullable_to_non_nullable
as int?,wsHeaders: freezed == wsHeaders ? _self.wsHeaders : wsHeaders // ignore: cast_nullable_to_non_nullable
as WebSocketHeaders?,xhttpExtra: freezed == xhttpExtra ? _self._xhttpExtra : xhttpExtra // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,finalmask: freezed == finalmask ? _self._finalmask : finalmask // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,
  ));
}

/// Create a copy of StreamSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SecurityOptionsCopyWith<$Res> get security {
  
  return $SecurityOptionsCopyWith<$Res>(_self.security, (value) {
    return _then(_self.copyWith(security: value));
  });
}
}

/// @nodoc
mixin _$ProtocolSettings {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ProtocolSettings);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ProtocolSettings()';
}


}

/// @nodoc
class $ProtocolSettingsCopyWith<$Res>  {
$ProtocolSettingsCopyWith(ProtocolSettings _, $Res Function(ProtocolSettings) __);
}


/// Adds pattern-matching-related methods to [ProtocolSettings].
extension ProtocolSettingsPatterns on ProtocolSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( VlessSettings value)?  vless,TResult Function( VmessSettings value)?  vmess,TResult Function( TrojanSettings value)?  trojan,TResult Function( ShadowsocksSettings value)?  shadowsocks,TResult Function( Hysteria2Settings value)?  hysteria2,TResult Function( WireguardSettings value)?  wireguard,TResult Function( SocksSettings value)?  socks,TResult Function( HttpSettings value)?  http,required TResult orElse(),}){
final _that = this;
switch (_that) {
case VlessSettings() when vless != null:
return vless(_that);case VmessSettings() when vmess != null:
return vmess(_that);case TrojanSettings() when trojan != null:
return trojan(_that);case ShadowsocksSettings() when shadowsocks != null:
return shadowsocks(_that);case Hysteria2Settings() when hysteria2 != null:
return hysteria2(_that);case WireguardSettings() when wireguard != null:
return wireguard(_that);case SocksSettings() when socks != null:
return socks(_that);case HttpSettings() when http != null:
return http(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( VlessSettings value)  vless,required TResult Function( VmessSettings value)  vmess,required TResult Function( TrojanSettings value)  trojan,required TResult Function( ShadowsocksSettings value)  shadowsocks,required TResult Function( Hysteria2Settings value)  hysteria2,required TResult Function( WireguardSettings value)  wireguard,required TResult Function( SocksSettings value)  socks,required TResult Function( HttpSettings value)  http,}){
final _that = this;
switch (_that) {
case VlessSettings():
return vless(_that);case VmessSettings():
return vmess(_that);case TrojanSettings():
return trojan(_that);case ShadowsocksSettings():
return shadowsocks(_that);case Hysteria2Settings():
return hysteria2(_that);case WireguardSettings():
return wireguard(_that);case SocksSettings():
return socks(_that);case HttpSettings():
return http(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( VlessSettings value)?  vless,TResult? Function( VmessSettings value)?  vmess,TResult? Function( TrojanSettings value)?  trojan,TResult? Function( ShadowsocksSettings value)?  shadowsocks,TResult? Function( Hysteria2Settings value)?  hysteria2,TResult? Function( WireguardSettings value)?  wireguard,TResult? Function( SocksSettings value)?  socks,TResult? Function( HttpSettings value)?  http,}){
final _that = this;
switch (_that) {
case VlessSettings() when vless != null:
return vless(_that);case VmessSettings() when vmess != null:
return vmess(_that);case TrojanSettings() when trojan != null:
return trojan(_that);case ShadowsocksSettings() when shadowsocks != null:
return shadowsocks(_that);case Hysteria2Settings() when hysteria2 != null:
return hysteria2(_that);case WireguardSettings() when wireguard != null:
return wireguard(_that);case SocksSettings() when socks != null:
return socks(_that);case HttpSettings() when http != null:
return http(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String id,  String encryption,  String? flow)?  vless,TResult Function( String id,  String security,  int alterId)?  vmess,TResult Function( String password)?  trojan,TResult Function( String method,  String password,  String? plugin,  String? pluginOptions)?  shadowsocks,TResult Function( String auth,  String? obfs,  String? obfsPassword,  String? hopPorts,  int? hopInterval,  int? upMbps,  int? downMbps)?  hysteria2,TResult Function( String secretKey,  String publicKey,  String? preSharedKey,  List<String> addresses,  List<String> allowedIPs,  List<String> dns,  List<int> reserved,  int? mtu,  int? keepAlive)?  wireguard,TResult Function( String? user,  String? pass)?  socks,TResult Function( String? user,  String? pass)?  http,required TResult orElse(),}) {final _that = this;
switch (_that) {
case VlessSettings() when vless != null:
return vless(_that.id,_that.encryption,_that.flow);case VmessSettings() when vmess != null:
return vmess(_that.id,_that.security,_that.alterId);case TrojanSettings() when trojan != null:
return trojan(_that.password);case ShadowsocksSettings() when shadowsocks != null:
return shadowsocks(_that.method,_that.password,_that.plugin,_that.pluginOptions);case Hysteria2Settings() when hysteria2 != null:
return hysteria2(_that.auth,_that.obfs,_that.obfsPassword,_that.hopPorts,_that.hopInterval,_that.upMbps,_that.downMbps);case WireguardSettings() when wireguard != null:
return wireguard(_that.secretKey,_that.publicKey,_that.preSharedKey,_that.addresses,_that.allowedIPs,_that.dns,_that.reserved,_that.mtu,_that.keepAlive);case SocksSettings() when socks != null:
return socks(_that.user,_that.pass);case HttpSettings() when http != null:
return http(_that.user,_that.pass);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String id,  String encryption,  String? flow)  vless,required TResult Function( String id,  String security,  int alterId)  vmess,required TResult Function( String password)  trojan,required TResult Function( String method,  String password,  String? plugin,  String? pluginOptions)  shadowsocks,required TResult Function( String auth,  String? obfs,  String? obfsPassword,  String? hopPorts,  int? hopInterval,  int? upMbps,  int? downMbps)  hysteria2,required TResult Function( String secretKey,  String publicKey,  String? preSharedKey,  List<String> addresses,  List<String> allowedIPs,  List<String> dns,  List<int> reserved,  int? mtu,  int? keepAlive)  wireguard,required TResult Function( String? user,  String? pass)  socks,required TResult Function( String? user,  String? pass)  http,}) {final _that = this;
switch (_that) {
case VlessSettings():
return vless(_that.id,_that.encryption,_that.flow);case VmessSettings():
return vmess(_that.id,_that.security,_that.alterId);case TrojanSettings():
return trojan(_that.password);case ShadowsocksSettings():
return shadowsocks(_that.method,_that.password,_that.plugin,_that.pluginOptions);case Hysteria2Settings():
return hysteria2(_that.auth,_that.obfs,_that.obfsPassword,_that.hopPorts,_that.hopInterval,_that.upMbps,_that.downMbps);case WireguardSettings():
return wireguard(_that.secretKey,_that.publicKey,_that.preSharedKey,_that.addresses,_that.allowedIPs,_that.dns,_that.reserved,_that.mtu,_that.keepAlive);case SocksSettings():
return socks(_that.user,_that.pass);case HttpSettings():
return http(_that.user,_that.pass);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String id,  String encryption,  String? flow)?  vless,TResult? Function( String id,  String security,  int alterId)?  vmess,TResult? Function( String password)?  trojan,TResult? Function( String method,  String password,  String? plugin,  String? pluginOptions)?  shadowsocks,TResult? Function( String auth,  String? obfs,  String? obfsPassword,  String? hopPorts,  int? hopInterval,  int? upMbps,  int? downMbps)?  hysteria2,TResult? Function( String secretKey,  String publicKey,  String? preSharedKey,  List<String> addresses,  List<String> allowedIPs,  List<String> dns,  List<int> reserved,  int? mtu,  int? keepAlive)?  wireguard,TResult? Function( String? user,  String? pass)?  socks,TResult? Function( String? user,  String? pass)?  http,}) {final _that = this;
switch (_that) {
case VlessSettings() when vless != null:
return vless(_that.id,_that.encryption,_that.flow);case VmessSettings() when vmess != null:
return vmess(_that.id,_that.security,_that.alterId);case TrojanSettings() when trojan != null:
return trojan(_that.password);case ShadowsocksSettings() when shadowsocks != null:
return shadowsocks(_that.method,_that.password,_that.plugin,_that.pluginOptions);case Hysteria2Settings() when hysteria2 != null:
return hysteria2(_that.auth,_that.obfs,_that.obfsPassword,_that.hopPorts,_that.hopInterval,_that.upMbps,_that.downMbps);case WireguardSettings() when wireguard != null:
return wireguard(_that.secretKey,_that.publicKey,_that.preSharedKey,_that.addresses,_that.allowedIPs,_that.dns,_that.reserved,_that.mtu,_that.keepAlive);case SocksSettings() when socks != null:
return socks(_that.user,_that.pass);case HttpSettings() when http != null:
return http(_that.user,_that.pass);case _:
  return null;

}
}

}

/// @nodoc


class VlessSettings extends ProtocolSettings {
  const VlessSettings({required this.id, this.encryption = 'none', this.flow}): super._();
  

 final  String id;
@JsonKey() final  String encryption;
 final  String? flow;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VlessSettingsCopyWith<VlessSettings> get copyWith => _$VlessSettingsCopyWithImpl<VlessSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is VlessSettings&&(identical(other.id, id) || other.id == id)&&(identical(other.encryption, encryption) || other.encryption == encryption)&&(identical(other.flow, flow) || other.flow == flow));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,encryption,flow);
}

@override
String toString() {
    return 'ProtocolSettings.vless(id: $id, encryption: $encryption, flow: $flow)';
}


}

/// @nodoc
abstract mixin class $VlessSettingsCopyWith<$Res> implements $ProtocolSettingsCopyWith<$Res> {
  factory $VlessSettingsCopyWith(VlessSettings value, $Res Function(VlessSettings) _then) = _$VlessSettingsCopyWithImpl;
@useResult
$Res call({
 String id, String encryption, String? flow
});




}
/// @nodoc
class _$VlessSettingsCopyWithImpl<$Res>
    implements $VlessSettingsCopyWith<$Res> {
  _$VlessSettingsCopyWithImpl(this._self, this._then);

  final VlessSettings _self;
  final $Res Function(VlessSettings) _then;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? encryption = null,Object? flow = freezed,}) {
  return _then(VlessSettings(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,encryption: null == encryption ? _self.encryption : encryption // ignore: cast_nullable_to_non_nullable
as String,flow: freezed == flow ? _self.flow : flow // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class VmessSettings extends ProtocolSettings {
  const VmessSettings({required this.id, this.security = 'auto', this.alterId = 0}): super._();
  

 final  String id;
/// Шифр: `auto`, `aes-128-gcm`, `chacha20-poly1305`, `none`, `zero`.
@JsonKey() final  String security;
/// Устаревший alterId. Xray поддерживает только 0 (VMessAEAD);
/// храним, чтобы не потерять при «поделиться».
@JsonKey() final  int alterId;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VmessSettingsCopyWith<VmessSettings> get copyWith => _$VmessSettingsCopyWithImpl<VmessSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is VmessSettings&&(identical(other.id, id) || other.id == id)&&(identical(other.security, security) || other.security == security)&&(identical(other.alterId, alterId) || other.alterId == alterId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,security,alterId);
}

@override
String toString() {
    return 'ProtocolSettings.vmess(id: $id, security: $security, alterId: $alterId)';
}


}

/// @nodoc
abstract mixin class $VmessSettingsCopyWith<$Res> implements $ProtocolSettingsCopyWith<$Res> {
  factory $VmessSettingsCopyWith(VmessSettings value, $Res Function(VmessSettings) _then) = _$VmessSettingsCopyWithImpl;
@useResult
$Res call({
 String id, String security, int alterId
});




}
/// @nodoc
class _$VmessSettingsCopyWithImpl<$Res>
    implements $VmessSettingsCopyWith<$Res> {
  _$VmessSettingsCopyWithImpl(this._self, this._then);

  final VmessSettings _self;
  final $Res Function(VmessSettings) _then;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? security = null,Object? alterId = null,}) {
  return _then(VmessSettings(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,security: null == security ? _self.security : security // ignore: cast_nullable_to_non_nullable
as String,alterId: null == alterId ? _self.alterId : alterId // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class TrojanSettings extends ProtocolSettings {
  const TrojanSettings({required this.password}): super._();
  

 final  String password;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TrojanSettingsCopyWith<TrojanSettings> get copyWith => _$TrojanSettingsCopyWithImpl<TrojanSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is TrojanSettings&&(identical(other.password, password) || other.password == password));
}


@override
int get hashCode {
    return Object.hash(runtimeType,password);
}

@override
String toString() {
    return 'ProtocolSettings.trojan(password: $password)';
}


}

/// @nodoc
abstract mixin class $TrojanSettingsCopyWith<$Res> implements $ProtocolSettingsCopyWith<$Res> {
  factory $TrojanSettingsCopyWith(TrojanSettings value, $Res Function(TrojanSettings) _then) = _$TrojanSettingsCopyWithImpl;
@useResult
$Res call({
 String password
});




}
/// @nodoc
class _$TrojanSettingsCopyWithImpl<$Res>
    implements $TrojanSettingsCopyWith<$Res> {
  _$TrojanSettingsCopyWithImpl(this._self, this._then);

  final TrojanSettings _self;
  final $Res Function(TrojanSettings) _then;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? password = null,}) {
  return _then(TrojanSettings(
password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class ShadowsocksSettings extends ProtocolSettings {
  const ShadowsocksSettings({required this.method, required this.password, this.plugin, this.pluginOptions}): super._();
  

 final  String method;
 final  String password;
/// Плагин (obfs-local, v2ray-plugin…). Xray плагины не поддерживает.
 final  String? plugin;
 final  String? pluginOptions;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ShadowsocksSettingsCopyWith<ShadowsocksSettings> get copyWith => _$ShadowsocksSettingsCopyWithImpl<ShadowsocksSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ShadowsocksSettings&&(identical(other.method, method) || other.method == method)&&(identical(other.password, password) || other.password == password)&&(identical(other.plugin, plugin) || other.plugin == plugin)&&(identical(other.pluginOptions, pluginOptions) || other.pluginOptions == pluginOptions));
}


@override
int get hashCode {
    return Object.hash(runtimeType,method,password,plugin,pluginOptions);
}

@override
String toString() {
    return 'ProtocolSettings.shadowsocks(method: $method, password: $password, plugin: $plugin, pluginOptions: $pluginOptions)';
}


}

/// @nodoc
abstract mixin class $ShadowsocksSettingsCopyWith<$Res> implements $ProtocolSettingsCopyWith<$Res> {
  factory $ShadowsocksSettingsCopyWith(ShadowsocksSettings value, $Res Function(ShadowsocksSettings) _then) = _$ShadowsocksSettingsCopyWithImpl;
@useResult
$Res call({
 String method, String password, String? plugin, String? pluginOptions
});




}
/// @nodoc
class _$ShadowsocksSettingsCopyWithImpl<$Res>
    implements $ShadowsocksSettingsCopyWith<$Res> {
  _$ShadowsocksSettingsCopyWithImpl(this._self, this._then);

  final ShadowsocksSettings _self;
  final $Res Function(ShadowsocksSettings) _then;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? method = null,Object? password = null,Object? plugin = freezed,Object? pluginOptions = freezed,}) {
  return _then(ShadowsocksSettings(
method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,plugin: freezed == plugin ? _self.plugin : plugin // ignore: cast_nullable_to_non_nullable
as String?,pluginOptions: freezed == pluginOptions ? _self.pluginOptions : pluginOptions // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class Hysteria2Settings extends ProtocolSettings {
  const Hysteria2Settings({required this.auth, this.obfs, this.obfsPassword, this.hopPorts, this.hopInterval, this.upMbps, this.downMbps}): super._();
  

 final  String auth;
/// Обфускация из ссылки (`obfs=salamander&obfs-password=`).
 final  String? obfs;
 final  String? obfsPassword;
/// Прыжки по портам (`443,20000-30000` в адресе или `mport=`).
 final  String? hopPorts;
 final  int? hopInterval;
 final  int? upMbps;
 final  int? downMbps;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$Hysteria2SettingsCopyWith<Hysteria2Settings> get copyWith => _$Hysteria2SettingsCopyWithImpl<Hysteria2Settings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Hysteria2Settings&&(identical(other.auth, auth) || other.auth == auth)&&(identical(other.obfs, obfs) || other.obfs == obfs)&&(identical(other.obfsPassword, obfsPassword) || other.obfsPassword == obfsPassword)&&(identical(other.hopPorts, hopPorts) || other.hopPorts == hopPorts)&&(identical(other.hopInterval, hopInterval) || other.hopInterval == hopInterval)&&(identical(other.upMbps, upMbps) || other.upMbps == upMbps)&&(identical(other.downMbps, downMbps) || other.downMbps == downMbps));
}


@override
int get hashCode {
    return Object.hash(runtimeType,auth,obfs,obfsPassword,hopPorts,hopInterval,upMbps,downMbps);
}

@override
String toString() {
    return 'ProtocolSettings.hysteria2(auth: $auth, obfs: $obfs, obfsPassword: $obfsPassword, hopPorts: $hopPorts, hopInterval: $hopInterval, upMbps: $upMbps, downMbps: $downMbps)';
}


}

/// @nodoc
abstract mixin class $Hysteria2SettingsCopyWith<$Res> implements $ProtocolSettingsCopyWith<$Res> {
  factory $Hysteria2SettingsCopyWith(Hysteria2Settings value, $Res Function(Hysteria2Settings) _then) = _$Hysteria2SettingsCopyWithImpl;
@useResult
$Res call({
 String auth, String? obfs, String? obfsPassword, String? hopPorts, int? hopInterval, int? upMbps, int? downMbps
});




}
/// @nodoc
class _$Hysteria2SettingsCopyWithImpl<$Res>
    implements $Hysteria2SettingsCopyWith<$Res> {
  _$Hysteria2SettingsCopyWithImpl(this._self, this._then);

  final Hysteria2Settings _self;
  final $Res Function(Hysteria2Settings) _then;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? auth = null,Object? obfs = freezed,Object? obfsPassword = freezed,Object? hopPorts = freezed,Object? hopInterval = freezed,Object? upMbps = freezed,Object? downMbps = freezed,}) {
  return _then(Hysteria2Settings(
auth: null == auth ? _self.auth : auth // ignore: cast_nullable_to_non_nullable
as String,obfs: freezed == obfs ? _self.obfs : obfs // ignore: cast_nullable_to_non_nullable
as String?,obfsPassword: freezed == obfsPassword ? _self.obfsPassword : obfsPassword // ignore: cast_nullable_to_non_nullable
as String?,hopPorts: freezed == hopPorts ? _self.hopPorts : hopPorts // ignore: cast_nullable_to_non_nullable
as String?,hopInterval: freezed == hopInterval ? _self.hopInterval : hopInterval // ignore: cast_nullable_to_non_nullable
as int?,upMbps: freezed == upMbps ? _self.upMbps : upMbps // ignore: cast_nullable_to_non_nullable
as int?,downMbps: freezed == downMbps ? _self.downMbps : downMbps // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc


class WireguardSettings extends ProtocolSettings {
  const WireguardSettings({required this.secretKey, required this.publicKey, this.preSharedKey,  List<String> addresses = const <String>[],  List<String> allowedIPs = const <String>[],  List<String> dns = const <String>[],  List<int> reserved = const <int>[], this.mtu, this.keepAlive}): _addresses = addresses,_allowedIPs = allowedIPs,_dns = dns,_reserved = reserved,super._();
  

 final  String secretKey;
 final  String publicKey;
 final  String? preSharedKey;
 final  List<String> _addresses;
@JsonKey() List<String> get addresses {
  if (_addresses is EqualUnmodifiableListView) return _addresses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_addresses);
}

 final  List<String> _allowedIPs;
@JsonKey() List<String> get allowedIPs {
  if (_allowedIPs is EqualUnmodifiableListView) return _allowedIPs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_allowedIPs);
}

 final  List<String> _dns;
@JsonKey() List<String> get dns {
  if (_dns is EqualUnmodifiableListView) return _dns;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_dns);
}

 final  List<int> _reserved;
@JsonKey() List<int> get reserved {
  if (_reserved is EqualUnmodifiableListView) return _reserved;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_reserved);
}

 final  int? mtu;
 final  int? keepAlive;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WireguardSettingsCopyWith<WireguardSettings> get copyWith => _$WireguardSettingsCopyWithImpl<WireguardSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WireguardSettings&&(identical(other.secretKey, secretKey) || other.secretKey == secretKey)&&(identical(other.publicKey, publicKey) || other.publicKey == publicKey)&&(identical(other.preSharedKey, preSharedKey) || other.preSharedKey == preSharedKey)&&const DeepCollectionEquality().equals(other.addresses, _addresses)&&const DeepCollectionEquality().equals(other.allowedIPs, _allowedIPs)&&const DeepCollectionEquality().equals(other.dns, _dns)&&const DeepCollectionEquality().equals(other.reserved, _reserved)&&(identical(other.mtu, mtu) || other.mtu == mtu)&&(identical(other.keepAlive, keepAlive) || other.keepAlive == keepAlive));
}


@override
int get hashCode {
    return Object.hash(runtimeType,secretKey,publicKey,preSharedKey,const DeepCollectionEquality().hash(_addresses),const DeepCollectionEquality().hash(_allowedIPs),const DeepCollectionEquality().hash(_dns),const DeepCollectionEquality().hash(_reserved),mtu,keepAlive);
}

@override
String toString() {
    return 'ProtocolSettings.wireguard(secretKey: $secretKey, publicKey: $publicKey, preSharedKey: $preSharedKey, addresses: $addresses, allowedIPs: $allowedIPs, dns: $dns, reserved: $reserved, mtu: $mtu, keepAlive: $keepAlive)';
}


}

/// @nodoc
abstract mixin class $WireguardSettingsCopyWith<$Res> implements $ProtocolSettingsCopyWith<$Res> {
  factory $WireguardSettingsCopyWith(WireguardSettings value, $Res Function(WireguardSettings) _then) = _$WireguardSettingsCopyWithImpl;
@useResult
$Res call({
 String secretKey, String publicKey, String? preSharedKey, List<String> addresses, List<String> allowedIPs, List<String> dns, List<int> reserved, int? mtu, int? keepAlive
});




}
/// @nodoc
class _$WireguardSettingsCopyWithImpl<$Res>
    implements $WireguardSettingsCopyWith<$Res> {
  _$WireguardSettingsCopyWithImpl(this._self, this._then);

  final WireguardSettings _self;
  final $Res Function(WireguardSettings) _then;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? secretKey = null,Object? publicKey = null,Object? preSharedKey = freezed,Object? addresses = null,Object? allowedIPs = null,Object? dns = null,Object? reserved = null,Object? mtu = freezed,Object? keepAlive = freezed,}) {
  return _then(WireguardSettings(
secretKey: null == secretKey ? _self.secretKey : secretKey // ignore: cast_nullable_to_non_nullable
as String,publicKey: null == publicKey ? _self.publicKey : publicKey // ignore: cast_nullable_to_non_nullable
as String,preSharedKey: freezed == preSharedKey ? _self.preSharedKey : preSharedKey // ignore: cast_nullable_to_non_nullable
as String?,addresses: null == addresses ? _self._addresses : addresses // ignore: cast_nullable_to_non_nullable
as List<String>,allowedIPs: null == allowedIPs ? _self._allowedIPs : allowedIPs // ignore: cast_nullable_to_non_nullable
as List<String>,dns: null == dns ? _self._dns : dns // ignore: cast_nullable_to_non_nullable
as List<String>,reserved: null == reserved ? _self._reserved : reserved // ignore: cast_nullable_to_non_nullable
as List<int>,mtu: freezed == mtu ? _self.mtu : mtu // ignore: cast_nullable_to_non_nullable
as int?,keepAlive: freezed == keepAlive ? _self.keepAlive : keepAlive // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc


class SocksSettings extends ProtocolSettings {
  const SocksSettings({this.user, this.pass}): super._();
  

 final  String? user;
 final  String? pass;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SocksSettingsCopyWith<SocksSettings> get copyWith => _$SocksSettingsCopyWithImpl<SocksSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SocksSettings&&(identical(other.user, user) || other.user == user)&&(identical(other.pass, pass) || other.pass == pass));
}


@override
int get hashCode {
    return Object.hash(runtimeType,user,pass);
}

@override
String toString() {
    return 'ProtocolSettings.socks(user: $user, pass: $pass)';
}


}

/// @nodoc
abstract mixin class $SocksSettingsCopyWith<$Res> implements $ProtocolSettingsCopyWith<$Res> {
  factory $SocksSettingsCopyWith(SocksSettings value, $Res Function(SocksSettings) _then) = _$SocksSettingsCopyWithImpl;
@useResult
$Res call({
 String? user, String? pass
});




}
/// @nodoc
class _$SocksSettingsCopyWithImpl<$Res>
    implements $SocksSettingsCopyWith<$Res> {
  _$SocksSettingsCopyWithImpl(this._self, this._then);

  final SocksSettings _self;
  final $Res Function(SocksSettings) _then;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? user = freezed,Object? pass = freezed,}) {
  return _then(SocksSettings(
user: freezed == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as String?,pass: freezed == pass ? _self.pass : pass // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class HttpSettings extends ProtocolSettings {
  const HttpSettings({this.user, this.pass}): super._();
  

 final  String? user;
 final  String? pass;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HttpSettingsCopyWith<HttpSettings> get copyWith => _$HttpSettingsCopyWithImpl<HttpSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HttpSettings&&(identical(other.user, user) || other.user == user)&&(identical(other.pass, pass) || other.pass == pass));
}


@override
int get hashCode {
    return Object.hash(runtimeType,user,pass);
}

@override
String toString() {
    return 'ProtocolSettings.http(user: $user, pass: $pass)';
}


}

/// @nodoc
abstract mixin class $HttpSettingsCopyWith<$Res> implements $ProtocolSettingsCopyWith<$Res> {
  factory $HttpSettingsCopyWith(HttpSettings value, $Res Function(HttpSettings) _then) = _$HttpSettingsCopyWithImpl;
@useResult
$Res call({
 String? user, String? pass
});




}
/// @nodoc
class _$HttpSettingsCopyWithImpl<$Res>
    implements $HttpSettingsCopyWith<$Res> {
  _$HttpSettingsCopyWithImpl(this._self, this._then);

  final HttpSettings _self;
  final $Res Function(HttpSettings) _then;

/// Create a copy of ProtocolSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? user = freezed,Object? pass = freezed,}) {
  return _then(HttpSettings(
user: freezed == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as String?,pass: freezed == pass ? _self.pass : pass // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$ProxyOutbound {

/// Домен или IP. IPv6 хранится БЕЗ квадратных скобок.
 String get address; int get port; ProtocolSettings get settings; StreamSettings get stream;
/// Create a copy of ProxyOutbound
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProxyOutboundCopyWith<ProxyOutbound> get copyWith => _$ProxyOutboundCopyWithImpl<ProxyOutbound>(this as ProxyOutbound, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProxyOutbound;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProxyOutbound&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.port, _this.port) || other.port == _this.port)&&(identical(other.settings, _this.settings) || other.settings == _this.settings)&&(identical(other.stream, _this.stream) || other.stream == _this.stream));
}


@override
int get hashCode {
  final _this = this as ProxyOutbound;
  return Object.hash(runtimeType,_this.address,_this.port,_this.settings,_this.stream);
}

@override
String toString() {
  final _this = this as ProxyOutbound;
  return 'ProxyOutbound(address: ${_this.address}, port: ${_this.port}, settings: ${_this.settings}, stream: ${_this.stream})';
}


}

/// @nodoc
abstract mixin class $ProxyOutboundCopyWith<$Res>  {
  factory $ProxyOutboundCopyWith(ProxyOutbound value, $Res Function(ProxyOutbound) _then) = _$ProxyOutboundCopyWithImpl;
@useResult
$Res call({
 String address, int port, ProtocolSettings settings, StreamSettings stream
});


$ProtocolSettingsCopyWith<$Res> get settings;$StreamSettingsCopyWith<$Res> get stream;

}
/// @nodoc
class _$ProxyOutboundCopyWithImpl<$Res>
    implements $ProxyOutboundCopyWith<$Res> {
  _$ProxyOutboundCopyWithImpl(this._self, this._then);

  final ProxyOutbound _self;
  final $Res Function(ProxyOutbound) _then;

/// Create a copy of ProxyOutbound
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? address = null,Object? port = null,Object? settings = null,Object? stream = null,}) {
  return _then(ProxyOutbound(
address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,settings: null == settings ? _self.settings : settings // ignore: cast_nullable_to_non_nullable
as ProtocolSettings,stream: null == stream ? _self.stream : stream // ignore: cast_nullable_to_non_nullable
as StreamSettings,
  ));
}
/// Create a copy of ProxyOutbound
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProtocolSettingsCopyWith<$Res> get settings {
  
  return $ProtocolSettingsCopyWith<$Res>(_self.settings, (value) {
    return _then(_self.copyWith(settings: value));
  });
}/// Create a copy of ProxyOutbound
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$StreamSettingsCopyWith<$Res> get stream {
  
  return $StreamSettingsCopyWith<$Res>(_self.stream, (value) {
    return _then(_self.copyWith(stream: value));
  });
}
}


/// Adds pattern-matching-related methods to [ProxyOutbound].
extension ProxyOutboundPatterns on ProxyOutbound {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProxyOutbound value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProxyOutbound() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProxyOutbound value)  $default,){
final _that = this;
switch (_that) {
case _ProxyOutbound():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProxyOutbound value)?  $default,){
final _that = this;
switch (_that) {
case _ProxyOutbound() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String address,  int port,  ProtocolSettings settings,  StreamSettings stream)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProxyOutbound() when $default != null:
return $default(_that.address,_that.port,_that.settings,_that.stream);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String address,  int port,  ProtocolSettings settings,  StreamSettings stream)  $default,) {final _that = this;
switch (_that) {
case _ProxyOutbound():
return $default(_that.address,_that.port,_that.settings,_that.stream);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String address,  int port,  ProtocolSettings settings,  StreamSettings stream)?  $default,) {final _that = this;
switch (_that) {
case _ProxyOutbound() when $default != null:
return $default(_that.address,_that.port,_that.settings,_that.stream);case _:
  return null;

}
}

}

/// @nodoc


class _ProxyOutbound extends ProxyOutbound {
  const _ProxyOutbound({required this.address, required this.port, required this.settings, this.stream = const StreamSettings()}): super._();
  

/// Домен или IP. IPv6 хранится БЕЗ квадратных скобок.
@override final  String address;
@override final  int port;
@override final  ProtocolSettings settings;
@override@JsonKey() final  StreamSettings stream;

/// Create a copy of ProxyOutbound
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProxyOutboundCopyWith<_ProxyOutbound> get copyWith => __$ProxyOutboundCopyWithImpl<_ProxyOutbound>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProxyOutbound&&(identical(other.address, address) || other.address == address)&&(identical(other.port, port) || other.port == port)&&(identical(other.settings, settings) || other.settings == settings)&&(identical(other.stream, stream) || other.stream == stream));
}


@override
int get hashCode {
    return Object.hash(runtimeType,address,port,settings,stream);
}

@override
String toString() {
    return 'ProxyOutbound(address: $address, port: $port, settings: $settings, stream: $stream)';
}


}

/// @nodoc
abstract mixin class _$ProxyOutboundCopyWith<$Res> implements $ProxyOutboundCopyWith<$Res> {
  factory _$ProxyOutboundCopyWith(_ProxyOutbound value, $Res Function(_ProxyOutbound) _then) = __$ProxyOutboundCopyWithImpl;
@override @useResult
$Res call({
 String address, int port, ProtocolSettings settings, StreamSettings stream
});


@override $ProtocolSettingsCopyWith<$Res> get settings;@override $StreamSettingsCopyWith<$Res> get stream;

}
/// @nodoc
class __$ProxyOutboundCopyWithImpl<$Res>
    implements _$ProxyOutboundCopyWith<$Res> {
  __$ProxyOutboundCopyWithImpl(this._self, this._then);

  final _ProxyOutbound _self;
  final $Res Function(_ProxyOutbound) _then;

/// Create a copy of ProxyOutbound
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? address = null,Object? port = null,Object? settings = null,Object? stream = null,}) {
  return _then(_ProxyOutbound(
address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,settings: null == settings ? _self.settings : settings // ignore: cast_nullable_to_non_nullable
as ProtocolSettings,stream: null == stream ? _self.stream : stream // ignore: cast_nullable_to_non_nullable
as StreamSettings,
  ));
}

/// Create a copy of ProxyOutbound
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProtocolSettingsCopyWith<$Res> get settings {
  
  return $ProtocolSettingsCopyWith<$Res>(_self.settings, (value) {
    return _then(_self.copyWith(settings: value));
  });
}/// Create a copy of ProxyOutbound
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$StreamSettingsCopyWith<$Res> get stream {
  
  return $StreamSettingsCopyWith<$Res>(_self.stream, (value) {
    return _then(_self.copyWith(stream: value));
  });
}
}

// dart format on
