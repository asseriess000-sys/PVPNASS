// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription_metadata.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TrafficInfo {

 int get uploadBytes; int get downloadBytes;/// Лимит в байтах; `0` или отсутствие — безлимит (так у Remnawave).
 int get totalBytes;/// Дата окончания; null при [neverExpires] или если срок неизвестен.
 DateTime? get expiresAt;/// `expire=0` (или пусто) — подписка бессрочная.
 bool get neverExpires;
/// Create a copy of TrafficInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TrafficInfoCopyWith<TrafficInfo> get copyWith => _$TrafficInfoCopyWithImpl<TrafficInfo>(this as TrafficInfo, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TrafficInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TrafficInfo&&(identical(other.uploadBytes, _this.uploadBytes) || other.uploadBytes == _this.uploadBytes)&&(identical(other.downloadBytes, _this.downloadBytes) || other.downloadBytes == _this.downloadBytes)&&(identical(other.totalBytes, _this.totalBytes) || other.totalBytes == _this.totalBytes)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.neverExpires, _this.neverExpires) || other.neverExpires == _this.neverExpires));
}


@override
int get hashCode {
  final _this = this as TrafficInfo;
  return Object.hash(runtimeType,_this.uploadBytes,_this.downloadBytes,_this.totalBytes,_this.expiresAt,_this.neverExpires);
}

@override
String toString() {
  final _this = this as TrafficInfo;
  return 'TrafficInfo(uploadBytes: ${_this.uploadBytes}, downloadBytes: ${_this.downloadBytes}, totalBytes: ${_this.totalBytes}, expiresAt: ${_this.expiresAt}, neverExpires: ${_this.neverExpires})';
}


}

/// @nodoc
abstract mixin class $TrafficInfoCopyWith<$Res>  {
  factory $TrafficInfoCopyWith(TrafficInfo value, $Res Function(TrafficInfo) _then) = _$TrafficInfoCopyWithImpl;
@useResult
$Res call({
 int uploadBytes, int downloadBytes, int totalBytes, DateTime? expiresAt, bool neverExpires
});




}
/// @nodoc
class _$TrafficInfoCopyWithImpl<$Res>
    implements $TrafficInfoCopyWith<$Res> {
  _$TrafficInfoCopyWithImpl(this._self, this._then);

  final TrafficInfo _self;
  final $Res Function(TrafficInfo) _then;

/// Create a copy of TrafficInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? uploadBytes = null,Object? downloadBytes = null,Object? totalBytes = null,Object? expiresAt = freezed,Object? neverExpires = null,}) {
  return _then(TrafficInfo(
uploadBytes: null == uploadBytes ? _self.uploadBytes : uploadBytes // ignore: cast_nullable_to_non_nullable
as int,downloadBytes: null == downloadBytes ? _self.downloadBytes : downloadBytes // ignore: cast_nullable_to_non_nullable
as int,totalBytes: null == totalBytes ? _self.totalBytes : totalBytes // ignore: cast_nullable_to_non_nullable
as int,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,neverExpires: null == neverExpires ? _self.neverExpires : neverExpires // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [TrafficInfo].
extension TrafficInfoPatterns on TrafficInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TrafficInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TrafficInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TrafficInfo value)  $default,){
final _that = this;
switch (_that) {
case _TrafficInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TrafficInfo value)?  $default,){
final _that = this;
switch (_that) {
case _TrafficInfo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int uploadBytes,  int downloadBytes,  int totalBytes,  DateTime? expiresAt,  bool neverExpires)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TrafficInfo() when $default != null:
return $default(_that.uploadBytes,_that.downloadBytes,_that.totalBytes,_that.expiresAt,_that.neverExpires);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int uploadBytes,  int downloadBytes,  int totalBytes,  DateTime? expiresAt,  bool neverExpires)  $default,) {final _that = this;
switch (_that) {
case _TrafficInfo():
return $default(_that.uploadBytes,_that.downloadBytes,_that.totalBytes,_that.expiresAt,_that.neverExpires);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int uploadBytes,  int downloadBytes,  int totalBytes,  DateTime? expiresAt,  bool neverExpires)?  $default,) {final _that = this;
switch (_that) {
case _TrafficInfo() when $default != null:
return $default(_that.uploadBytes,_that.downloadBytes,_that.totalBytes,_that.expiresAt,_that.neverExpires);case _:
  return null;

}
}

}

/// @nodoc


class _TrafficInfo extends TrafficInfo {
  const _TrafficInfo({this.uploadBytes = 0, this.downloadBytes = 0, this.totalBytes = 0, this.expiresAt, this.neverExpires = true}): super._();
  

@override@JsonKey() final  int uploadBytes;
@override@JsonKey() final  int downloadBytes;
/// Лимит в байтах; `0` или отсутствие — безлимит (так у Remnawave).
@override@JsonKey() final  int totalBytes;
/// Дата окончания; null при [neverExpires] или если срок неизвестен.
@override final  DateTime? expiresAt;
/// `expire=0` (или пусто) — подписка бессрочная.
@override@JsonKey() final  bool neverExpires;

/// Create a copy of TrafficInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TrafficInfoCopyWith<_TrafficInfo> get copyWith => __$TrafficInfoCopyWithImpl<_TrafficInfo>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TrafficInfo&&(identical(other.uploadBytes, uploadBytes) || other.uploadBytes == uploadBytes)&&(identical(other.downloadBytes, downloadBytes) || other.downloadBytes == downloadBytes)&&(identical(other.totalBytes, totalBytes) || other.totalBytes == totalBytes)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.neverExpires, neverExpires) || other.neverExpires == neverExpires));
}


@override
int get hashCode {
    return Object.hash(runtimeType,uploadBytes,downloadBytes,totalBytes,expiresAt,neverExpires);
}

@override
String toString() {
    return 'TrafficInfo(uploadBytes: $uploadBytes, downloadBytes: $downloadBytes, totalBytes: $totalBytes, expiresAt: $expiresAt, neverExpires: $neverExpires)';
}


}

/// @nodoc
abstract mixin class _$TrafficInfoCopyWith<$Res> implements $TrafficInfoCopyWith<$Res> {
  factory _$TrafficInfoCopyWith(_TrafficInfo value, $Res Function(_TrafficInfo) _then) = __$TrafficInfoCopyWithImpl;
@override @useResult
$Res call({
 int uploadBytes, int downloadBytes, int totalBytes, DateTime? expiresAt, bool neverExpires
});




}
/// @nodoc
class __$TrafficInfoCopyWithImpl<$Res>
    implements _$TrafficInfoCopyWith<$Res> {
  __$TrafficInfoCopyWithImpl(this._self, this._then);

  final _TrafficInfo _self;
  final $Res Function(_TrafficInfo) _then;

/// Create a copy of TrafficInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? uploadBytes = null,Object? downloadBytes = null,Object? totalBytes = null,Object? expiresAt = freezed,Object? neverExpires = null,}) {
  return _then(_TrafficInfo(
uploadBytes: null == uploadBytes ? _self.uploadBytes : uploadBytes // ignore: cast_nullable_to_non_nullable
as int,downloadBytes: null == downloadBytes ? _self.downloadBytes : downloadBytes // ignore: cast_nullable_to_non_nullable
as int,totalBytes: null == totalBytes ? _self.totalBytes : totalBytes // ignore: cast_nullable_to_non_nullable
as int,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,neverExpires: null == neverExpires ? _self.neverExpires : neverExpires // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$HwidStatus {

/// `x-hwid-active: true` — на панели включён учёт устройств.
 bool get active;/// `x-hwid-not-supported: true` — панель не получила (или не приняла) наш x-hwid.
 bool get notSupported;/// `x-hwid-max-devices-reached: true` — исчерпан лимит устройств.
 bool get maxDevicesReached;/// `x-hwid-limit: true` — то же, для совместимости с v2RayTun.
 bool get limit;
/// Create a copy of HwidStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HwidStatusCopyWith<HwidStatus> get copyWith => _$HwidStatusCopyWithImpl<HwidStatus>(this as HwidStatus, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HwidStatus;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HwidStatus&&(identical(other.active, _this.active) || other.active == _this.active)&&(identical(other.notSupported, _this.notSupported) || other.notSupported == _this.notSupported)&&(identical(other.maxDevicesReached, _this.maxDevicesReached) || other.maxDevicesReached == _this.maxDevicesReached)&&(identical(other.limit, _this.limit) || other.limit == _this.limit));
}


@override
int get hashCode {
  final _this = this as HwidStatus;
  return Object.hash(runtimeType,_this.active,_this.notSupported,_this.maxDevicesReached,_this.limit);
}

@override
String toString() {
  final _this = this as HwidStatus;
  return 'HwidStatus(active: ${_this.active}, notSupported: ${_this.notSupported}, maxDevicesReached: ${_this.maxDevicesReached}, limit: ${_this.limit})';
}


}

/// @nodoc
abstract mixin class $HwidStatusCopyWith<$Res>  {
  factory $HwidStatusCopyWith(HwidStatus value, $Res Function(HwidStatus) _then) = _$HwidStatusCopyWithImpl;
@useResult
$Res call({
 bool active, bool notSupported, bool maxDevicesReached, bool limit
});




}
/// @nodoc
class _$HwidStatusCopyWithImpl<$Res>
    implements $HwidStatusCopyWith<$Res> {
  _$HwidStatusCopyWithImpl(this._self, this._then);

  final HwidStatus _self;
  final $Res Function(HwidStatus) _then;

/// Create a copy of HwidStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? active = null,Object? notSupported = null,Object? maxDevicesReached = null,Object? limit = null,}) {
  return _then(HwidStatus(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,notSupported: null == notSupported ? _self.notSupported : notSupported // ignore: cast_nullable_to_non_nullable
as bool,maxDevicesReached: null == maxDevicesReached ? _self.maxDevicesReached : maxDevicesReached // ignore: cast_nullable_to_non_nullable
as bool,limit: null == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [HwidStatus].
extension HwidStatusPatterns on HwidStatus {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HwidStatus value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HwidStatus() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HwidStatus value)  $default,){
final _that = this;
switch (_that) {
case _HwidStatus():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HwidStatus value)?  $default,){
final _that = this;
switch (_that) {
case _HwidStatus() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool active,  bool notSupported,  bool maxDevicesReached,  bool limit)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HwidStatus() when $default != null:
return $default(_that.active,_that.notSupported,_that.maxDevicesReached,_that.limit);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool active,  bool notSupported,  bool maxDevicesReached,  bool limit)  $default,) {final _that = this;
switch (_that) {
case _HwidStatus():
return $default(_that.active,_that.notSupported,_that.maxDevicesReached,_that.limit);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool active,  bool notSupported,  bool maxDevicesReached,  bool limit)?  $default,) {final _that = this;
switch (_that) {
case _HwidStatus() when $default != null:
return $default(_that.active,_that.notSupported,_that.maxDevicesReached,_that.limit);case _:
  return null;

}
}

}

/// @nodoc


class _HwidStatus extends HwidStatus {
  const _HwidStatus({this.active = false, this.notSupported = false, this.maxDevicesReached = false, this.limit = false}): super._();
  

/// `x-hwid-active: true` — на панели включён учёт устройств.
@override@JsonKey() final  bool active;
/// `x-hwid-not-supported: true` — панель не получила (или не приняла) наш x-hwid.
@override@JsonKey() final  bool notSupported;
/// `x-hwid-max-devices-reached: true` — исчерпан лимит устройств.
@override@JsonKey() final  bool maxDevicesReached;
/// `x-hwid-limit: true` — то же, для совместимости с v2RayTun.
@override@JsonKey() final  bool limit;

/// Create a copy of HwidStatus
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HwidStatusCopyWith<_HwidStatus> get copyWith => __$HwidStatusCopyWithImpl<_HwidStatus>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HwidStatus&&(identical(other.active, active) || other.active == active)&&(identical(other.notSupported, notSupported) || other.notSupported == notSupported)&&(identical(other.maxDevicesReached, maxDevicesReached) || other.maxDevicesReached == maxDevicesReached)&&(identical(other.limit, limit) || other.limit == limit));
}


@override
int get hashCode {
    return Object.hash(runtimeType,active,notSupported,maxDevicesReached,limit);
}

@override
String toString() {
    return 'HwidStatus(active: $active, notSupported: $notSupported, maxDevicesReached: $maxDevicesReached, limit: $limit)';
}


}

/// @nodoc
abstract mixin class _$HwidStatusCopyWith<$Res> implements $HwidStatusCopyWith<$Res> {
  factory _$HwidStatusCopyWith(_HwidStatus value, $Res Function(_HwidStatus) _then) = __$HwidStatusCopyWithImpl;
@override @useResult
$Res call({
 bool active, bool notSupported, bool maxDevicesReached, bool limit
});




}
/// @nodoc
class __$HwidStatusCopyWithImpl<$Res>
    implements _$HwidStatusCopyWith<$Res> {
  __$HwidStatusCopyWithImpl(this._self, this._then);

  final _HwidStatus _self;
  final $Res Function(_HwidStatus) _then;

/// Create a copy of HwidStatus
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? active = null,Object? notSupported = null,Object? maxDevicesReached = null,Object? limit = null,}) {
  return _then(_HwidStatus(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,notSupported: null == notSupported ? _self.notSupported : notSupported // ignore: cast_nullable_to_non_nullable
as bool,maxDevicesReached: null == maxDevicesReached ? _self.maxDevicesReached : maxDevicesReached // ignore: cast_nullable_to_non_nullable
as bool,limit: null == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$SubscriptionMetadata {

/// `profile-title` (может прийти как `base64:…`).
 String? get title;/// Имя файла из `content-disposition` — запасное имя подписки.
 String? get fileName;/// `profile-update-interval`, часы.
 int? get updateIntervalHours; TrafficInfo? get traffic;/// `subscription-refill-date` — когда обнулится трафик.
 DateTime? get refillAt;/// `support-url` — кнопка «Поддержка».
 String? get supportUrl;/// `profile-web-page-url` — кнопка «Открыть страницу».
 String? get webPageUrl;/// `announce` — баннер объявления (может быть многострочным).
 String? get announce;/// `routing` — правила маршрутизации в стиле Happ (пока храним как есть).
 String? get routing; HwidStatus get hwid;
/// Create a copy of SubscriptionMetadata
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubscriptionMetadataCopyWith<SubscriptionMetadata> get copyWith => _$SubscriptionMetadataCopyWithImpl<SubscriptionMetadata>(this as SubscriptionMetadata, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SubscriptionMetadata;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SubscriptionMetadata&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.fileName, _this.fileName) || other.fileName == _this.fileName)&&(identical(other.updateIntervalHours, _this.updateIntervalHours) || other.updateIntervalHours == _this.updateIntervalHours)&&(identical(other.traffic, _this.traffic) || other.traffic == _this.traffic)&&(identical(other.refillAt, _this.refillAt) || other.refillAt == _this.refillAt)&&(identical(other.supportUrl, _this.supportUrl) || other.supportUrl == _this.supportUrl)&&(identical(other.webPageUrl, _this.webPageUrl) || other.webPageUrl == _this.webPageUrl)&&(identical(other.announce, _this.announce) || other.announce == _this.announce)&&(identical(other.routing, _this.routing) || other.routing == _this.routing)&&(identical(other.hwid, _this.hwid) || other.hwid == _this.hwid));
}


@override
int get hashCode {
  final _this = this as SubscriptionMetadata;
  return Object.hash(runtimeType,_this.title,_this.fileName,_this.updateIntervalHours,_this.traffic,_this.refillAt,_this.supportUrl,_this.webPageUrl,_this.announce,_this.routing,_this.hwid);
}

@override
String toString() {
  final _this = this as SubscriptionMetadata;
  return 'SubscriptionMetadata(title: ${_this.title}, fileName: ${_this.fileName}, updateIntervalHours: ${_this.updateIntervalHours}, traffic: ${_this.traffic}, refillAt: ${_this.refillAt}, supportUrl: ${_this.supportUrl}, webPageUrl: ${_this.webPageUrl}, announce: ${_this.announce}, routing: ${_this.routing}, hwid: ${_this.hwid})';
}


}

/// @nodoc
abstract mixin class $SubscriptionMetadataCopyWith<$Res>  {
  factory $SubscriptionMetadataCopyWith(SubscriptionMetadata value, $Res Function(SubscriptionMetadata) _then) = _$SubscriptionMetadataCopyWithImpl;
@useResult
$Res call({
 String? title, String? fileName, int? updateIntervalHours, TrafficInfo? traffic, DateTime? refillAt, String? supportUrl, String? webPageUrl, String? announce, String? routing, HwidStatus hwid
});


$TrafficInfoCopyWith<$Res>? get traffic;$HwidStatusCopyWith<$Res> get hwid;

}
/// @nodoc
class _$SubscriptionMetadataCopyWithImpl<$Res>
    implements $SubscriptionMetadataCopyWith<$Res> {
  _$SubscriptionMetadataCopyWithImpl(this._self, this._then);

  final SubscriptionMetadata _self;
  final $Res Function(SubscriptionMetadata) _then;

/// Create a copy of SubscriptionMetadata
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = freezed,Object? fileName = freezed,Object? updateIntervalHours = freezed,Object? traffic = freezed,Object? refillAt = freezed,Object? supportUrl = freezed,Object? webPageUrl = freezed,Object? announce = freezed,Object? routing = freezed,Object? hwid = null,}) {
  return _then(SubscriptionMetadata(
title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,fileName: freezed == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String?,updateIntervalHours: freezed == updateIntervalHours ? _self.updateIntervalHours : updateIntervalHours // ignore: cast_nullable_to_non_nullable
as int?,traffic: freezed == traffic ? _self.traffic : traffic // ignore: cast_nullable_to_non_nullable
as TrafficInfo?,refillAt: freezed == refillAt ? _self.refillAt : refillAt // ignore: cast_nullable_to_non_nullable
as DateTime?,supportUrl: freezed == supportUrl ? _self.supportUrl : supportUrl // ignore: cast_nullable_to_non_nullable
as String?,webPageUrl: freezed == webPageUrl ? _self.webPageUrl : webPageUrl // ignore: cast_nullable_to_non_nullable
as String?,announce: freezed == announce ? _self.announce : announce // ignore: cast_nullable_to_non_nullable
as String?,routing: freezed == routing ? _self.routing : routing // ignore: cast_nullable_to_non_nullable
as String?,hwid: null == hwid ? _self.hwid : hwid // ignore: cast_nullable_to_non_nullable
as HwidStatus,
  ));
}
/// Create a copy of SubscriptionMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TrafficInfoCopyWith<$Res>? get traffic {
    if (_self.traffic == null) {
    return null;
  }

  return $TrafficInfoCopyWith<$Res>(_self.traffic!, (value) {
    return _then(_self.copyWith(traffic: value));
  });
}/// Create a copy of SubscriptionMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HwidStatusCopyWith<$Res> get hwid {
  
  return $HwidStatusCopyWith<$Res>(_self.hwid, (value) {
    return _then(_self.copyWith(hwid: value));
  });
}
}


/// Adds pattern-matching-related methods to [SubscriptionMetadata].
extension SubscriptionMetadataPatterns on SubscriptionMetadata {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SubscriptionMetadata value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SubscriptionMetadata() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SubscriptionMetadata value)  $default,){
final _that = this;
switch (_that) {
case _SubscriptionMetadata():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SubscriptionMetadata value)?  $default,){
final _that = this;
switch (_that) {
case _SubscriptionMetadata() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? title,  String? fileName,  int? updateIntervalHours,  TrafficInfo? traffic,  DateTime? refillAt,  String? supportUrl,  String? webPageUrl,  String? announce,  String? routing,  HwidStatus hwid)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SubscriptionMetadata() when $default != null:
return $default(_that.title,_that.fileName,_that.updateIntervalHours,_that.traffic,_that.refillAt,_that.supportUrl,_that.webPageUrl,_that.announce,_that.routing,_that.hwid);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? title,  String? fileName,  int? updateIntervalHours,  TrafficInfo? traffic,  DateTime? refillAt,  String? supportUrl,  String? webPageUrl,  String? announce,  String? routing,  HwidStatus hwid)  $default,) {final _that = this;
switch (_that) {
case _SubscriptionMetadata():
return $default(_that.title,_that.fileName,_that.updateIntervalHours,_that.traffic,_that.refillAt,_that.supportUrl,_that.webPageUrl,_that.announce,_that.routing,_that.hwid);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? title,  String? fileName,  int? updateIntervalHours,  TrafficInfo? traffic,  DateTime? refillAt,  String? supportUrl,  String? webPageUrl,  String? announce,  String? routing,  HwidStatus hwid)?  $default,) {final _that = this;
switch (_that) {
case _SubscriptionMetadata() when $default != null:
return $default(_that.title,_that.fileName,_that.updateIntervalHours,_that.traffic,_that.refillAt,_that.supportUrl,_that.webPageUrl,_that.announce,_that.routing,_that.hwid);case _:
  return null;

}
}

}

/// @nodoc


class _SubscriptionMetadata extends SubscriptionMetadata {
  const _SubscriptionMetadata({this.title, this.fileName, this.updateIntervalHours, this.traffic, this.refillAt, this.supportUrl, this.webPageUrl, this.announce, this.routing, this.hwid = const HwidStatus()}): super._();
  

/// `profile-title` (может прийти как `base64:…`).
@override final  String? title;
/// Имя файла из `content-disposition` — запасное имя подписки.
@override final  String? fileName;
/// `profile-update-interval`, часы.
@override final  int? updateIntervalHours;
@override final  TrafficInfo? traffic;
/// `subscription-refill-date` — когда обнулится трафик.
@override final  DateTime? refillAt;
/// `support-url` — кнопка «Поддержка».
@override final  String? supportUrl;
/// `profile-web-page-url` — кнопка «Открыть страницу».
@override final  String? webPageUrl;
/// `announce` — баннер объявления (может быть многострочным).
@override final  String? announce;
/// `routing` — правила маршрутизации в стиле Happ (пока храним как есть).
@override final  String? routing;
@override@JsonKey() final  HwidStatus hwid;

/// Create a copy of SubscriptionMetadata
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubscriptionMetadataCopyWith<_SubscriptionMetadata> get copyWith => __$SubscriptionMetadataCopyWithImpl<_SubscriptionMetadata>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SubscriptionMetadata&&(identical(other.title, title) || other.title == title)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&(identical(other.updateIntervalHours, updateIntervalHours) || other.updateIntervalHours == updateIntervalHours)&&(identical(other.traffic, traffic) || other.traffic == traffic)&&(identical(other.refillAt, refillAt) || other.refillAt == refillAt)&&(identical(other.supportUrl, supportUrl) || other.supportUrl == supportUrl)&&(identical(other.webPageUrl, webPageUrl) || other.webPageUrl == webPageUrl)&&(identical(other.announce, announce) || other.announce == announce)&&(identical(other.routing, routing) || other.routing == routing)&&(identical(other.hwid, hwid) || other.hwid == hwid));
}


@override
int get hashCode {
    return Object.hash(runtimeType,title,fileName,updateIntervalHours,traffic,refillAt,supportUrl,webPageUrl,announce,routing,hwid);
}

@override
String toString() {
    return 'SubscriptionMetadata(title: $title, fileName: $fileName, updateIntervalHours: $updateIntervalHours, traffic: $traffic, refillAt: $refillAt, supportUrl: $supportUrl, webPageUrl: $webPageUrl, announce: $announce, routing: $routing, hwid: $hwid)';
}


}

/// @nodoc
abstract mixin class _$SubscriptionMetadataCopyWith<$Res> implements $SubscriptionMetadataCopyWith<$Res> {
  factory _$SubscriptionMetadataCopyWith(_SubscriptionMetadata value, $Res Function(_SubscriptionMetadata) _then) = __$SubscriptionMetadataCopyWithImpl;
@override @useResult
$Res call({
 String? title, String? fileName, int? updateIntervalHours, TrafficInfo? traffic, DateTime? refillAt, String? supportUrl, String? webPageUrl, String? announce, String? routing, HwidStatus hwid
});


@override $TrafficInfoCopyWith<$Res>? get traffic;@override $HwidStatusCopyWith<$Res> get hwid;

}
/// @nodoc
class __$SubscriptionMetadataCopyWithImpl<$Res>
    implements _$SubscriptionMetadataCopyWith<$Res> {
  __$SubscriptionMetadataCopyWithImpl(this._self, this._then);

  final _SubscriptionMetadata _self;
  final $Res Function(_SubscriptionMetadata) _then;

/// Create a copy of SubscriptionMetadata
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? title = freezed,Object? fileName = freezed,Object? updateIntervalHours = freezed,Object? traffic = freezed,Object? refillAt = freezed,Object? supportUrl = freezed,Object? webPageUrl = freezed,Object? announce = freezed,Object? routing = freezed,Object? hwid = null,}) {
  return _then(_SubscriptionMetadata(
title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,fileName: freezed == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String?,updateIntervalHours: freezed == updateIntervalHours ? _self.updateIntervalHours : updateIntervalHours // ignore: cast_nullable_to_non_nullable
as int?,traffic: freezed == traffic ? _self.traffic : traffic // ignore: cast_nullable_to_non_nullable
as TrafficInfo?,refillAt: freezed == refillAt ? _self.refillAt : refillAt // ignore: cast_nullable_to_non_nullable
as DateTime?,supportUrl: freezed == supportUrl ? _self.supportUrl : supportUrl // ignore: cast_nullable_to_non_nullable
as String?,webPageUrl: freezed == webPageUrl ? _self.webPageUrl : webPageUrl // ignore: cast_nullable_to_non_nullable
as String?,announce: freezed == announce ? _self.announce : announce // ignore: cast_nullable_to_non_nullable
as String?,routing: freezed == routing ? _self.routing : routing // ignore: cast_nullable_to_non_nullable
as String?,hwid: null == hwid ? _self.hwid : hwid // ignore: cast_nullable_to_non_nullable
as HwidStatus,
  ));
}

/// Create a copy of SubscriptionMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TrafficInfoCopyWith<$Res>? get traffic {
    if (_self.traffic == null) {
    return null;
  }

  return $TrafficInfoCopyWith<$Res>(_self.traffic!, (value) {
    return _then(_self.copyWith(traffic: value));
  });
}/// Create a copy of SubscriptionMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HwidStatusCopyWith<$Res> get hwid {
  
  return $HwidStatusCopyWith<$Res>(_self.hwid, (value) {
    return _then(_self.copyWith(hwid: value));
  });
}
}

// dart format on
