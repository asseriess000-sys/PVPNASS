// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SubscriptionEntry {

/// Стабильный ключ (адрес+порт+учётка+параметры, без имени):
/// по нему при обновлении понимаем, что это «тот же» сервер.
 String get stableKey;
/// Create a copy of SubscriptionEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubscriptionEntryCopyWith<SubscriptionEntry> get copyWith => _$SubscriptionEntryCopyWithImpl<SubscriptionEntry>(this as SubscriptionEntry, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SubscriptionEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SubscriptionEntry&&(identical(other.stableKey, _this.stableKey) || other.stableKey == _this.stableKey));
}


@override
int get hashCode {
  final _this = this as SubscriptionEntry;
  return Object.hash(runtimeType,_this.stableKey);
}

@override
String toString() {
  final _this = this as SubscriptionEntry;
  return 'SubscriptionEntry(stableKey: ${_this.stableKey})';
}


}

/// @nodoc
abstract mixin class $SubscriptionEntryCopyWith<$Res>  {
  factory $SubscriptionEntryCopyWith(SubscriptionEntry value, $Res Function(SubscriptionEntry) _then) = _$SubscriptionEntryCopyWithImpl;
@useResult
$Res call({
 String stableKey
});




}
/// @nodoc
class _$SubscriptionEntryCopyWithImpl<$Res>
    implements $SubscriptionEntryCopyWith<$Res> {
  _$SubscriptionEntryCopyWithImpl(this._self, this._then);

  final SubscriptionEntry _self;
  final $Res Function(SubscriptionEntry) _then;

/// Create a copy of SubscriptionEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? stableKey = null,}) {
  return _then(_self.copyWith(
stableKey: null == stableKey ? _self.stableKey : stableKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SubscriptionEntry].
extension SubscriptionEntryPatterns on SubscriptionEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( NodeEntry value)?  node,TResult Function( SubscriptionSeparator value)?  separator,required TResult orElse(),}){
final _that = this;
switch (_that) {
case NodeEntry() when node != null:
return node(_that);case SubscriptionSeparator() when separator != null:
return separator(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( NodeEntry value)  node,required TResult Function( SubscriptionSeparator value)  separator,}){
final _that = this;
switch (_that) {
case NodeEntry():
return node(_that);case SubscriptionSeparator():
return separator(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( NodeEntry value)?  node,TResult? Function( SubscriptionSeparator value)?  separator,}){
final _that = this;
switch (_that) {
case NodeEntry() when node != null:
return node(_that);case SubscriptionSeparator() when separator != null:
return separator(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( ServerNode node,  String stableKey,  bool isAutoSelect)?  node,TResult Function( String title,  SeparatorKind kind,  String stableKey)?  separator,required TResult orElse(),}) {final _that = this;
switch (_that) {
case NodeEntry() when node != null:
return node(_that.node,_that.stableKey,_that.isAutoSelect);case SubscriptionSeparator() when separator != null:
return separator(_that.title,_that.kind,_that.stableKey);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( ServerNode node,  String stableKey,  bool isAutoSelect)  node,required TResult Function( String title,  SeparatorKind kind,  String stableKey)  separator,}) {final _that = this;
switch (_that) {
case NodeEntry():
return node(_that.node,_that.stableKey,_that.isAutoSelect);case SubscriptionSeparator():
return separator(_that.title,_that.kind,_that.stableKey);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( ServerNode node,  String stableKey,  bool isAutoSelect)?  node,TResult? Function( String title,  SeparatorKind kind,  String stableKey)?  separator,}) {final _that = this;
switch (_that) {
case NodeEntry() when node != null:
return node(_that.node,_that.stableKey,_that.isAutoSelect);case SubscriptionSeparator() when separator != null:
return separator(_that.title,_that.kind,_that.stableKey);case _:
  return null;

}
}

}

/// @nodoc


class NodeEntry implements SubscriptionEntry {
  const NodeEntry({required this.node, required this.stableKey, this.isAutoSelect = false});
  

 final  ServerNode node;
/// Стабильный ключ (адрес+порт+учётка+параметры, без имени):
/// по нему при обновлении понимаем, что это «тот же» сервер.
@override final  String stableKey;
/// Узел-«Автовыбор» (балансировщик на стороне панели) — бейдж в UI.
@JsonKey() final  bool isAutoSelect;

/// Create a copy of SubscriptionEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NodeEntryCopyWith<NodeEntry> get copyWith => _$NodeEntryCopyWithImpl<NodeEntry>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NodeEntry&&(identical(other.node, node) || other.node == node)&&(identical(other.stableKey, stableKey) || other.stableKey == stableKey)&&(identical(other.isAutoSelect, isAutoSelect) || other.isAutoSelect == isAutoSelect));
}


@override
int get hashCode {
    return Object.hash(runtimeType,node,stableKey,isAutoSelect);
}

@override
String toString() {
    return 'SubscriptionEntry.node(node: $node, stableKey: $stableKey, isAutoSelect: $isAutoSelect)';
}


}

/// @nodoc
abstract mixin class $NodeEntryCopyWith<$Res> implements $SubscriptionEntryCopyWith<$Res> {
  factory $NodeEntryCopyWith(NodeEntry value, $Res Function(NodeEntry) _then) = _$NodeEntryCopyWithImpl;
@override @useResult
$Res call({
 ServerNode node, String stableKey, bool isAutoSelect
});


$ServerNodeCopyWith<$Res> get node;

}
/// @nodoc
class _$NodeEntryCopyWithImpl<$Res>
    implements $NodeEntryCopyWith<$Res> {
  _$NodeEntryCopyWithImpl(this._self, this._then);

  final NodeEntry _self;
  final $Res Function(NodeEntry) _then;

/// Create a copy of SubscriptionEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? node = null,Object? stableKey = null,Object? isAutoSelect = null,}) {
  return _then(NodeEntry(
node: null == node ? _self.node : node // ignore: cast_nullable_to_non_nullable
as ServerNode,stableKey: null == stableKey ? _self.stableKey : stableKey // ignore: cast_nullable_to_non_nullable
as String,isAutoSelect: null == isAutoSelect ? _self.isAutoSelect : isAutoSelect // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of SubscriptionEntry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ServerNodeCopyWith<$Res> get node {
  
  return $ServerNodeCopyWith<$Res>(_self.node, (value) {
    return _then(_self.copyWith(node: value));
  });
}
}

/// @nodoc


class SubscriptionSeparator implements SubscriptionEntry {
  const SubscriptionSeparator({required this.title, required this.kind, required this.stableKey});
  

 final  String title;
 final  SeparatorKind kind;
@override final  String stableKey;

/// Create a copy of SubscriptionEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubscriptionSeparatorCopyWith<SubscriptionSeparator> get copyWith => _$SubscriptionSeparatorCopyWithImpl<SubscriptionSeparator>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SubscriptionSeparator&&(identical(other.title, title) || other.title == title)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.stableKey, stableKey) || other.stableKey == stableKey));
}


@override
int get hashCode {
    return Object.hash(runtimeType,title,kind,stableKey);
}

@override
String toString() {
    return 'SubscriptionEntry.separator(title: $title, kind: $kind, stableKey: $stableKey)';
}


}

/// @nodoc
abstract mixin class $SubscriptionSeparatorCopyWith<$Res> implements $SubscriptionEntryCopyWith<$Res> {
  factory $SubscriptionSeparatorCopyWith(SubscriptionSeparator value, $Res Function(SubscriptionSeparator) _then) = _$SubscriptionSeparatorCopyWithImpl;
@override @useResult
$Res call({
 String title, SeparatorKind kind, String stableKey
});




}
/// @nodoc
class _$SubscriptionSeparatorCopyWithImpl<$Res>
    implements $SubscriptionSeparatorCopyWith<$Res> {
  _$SubscriptionSeparatorCopyWithImpl(this._self, this._then);

  final SubscriptionSeparator _self;
  final $Res Function(SubscriptionSeparator) _then;

/// Create a copy of SubscriptionEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? title = null,Object? kind = null,Object? stableKey = null,}) {
  return _then(SubscriptionSeparator(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SeparatorKind,stableKey: null == stableKey ? _self.stableKey : stableKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$EntryFailure {

/// Номер строки (с 1) или индекс элемента JSON-массива (с 1).
 int get position; EntryFailureReason get reason;/// Схема ссылки, если её удалось понять (`tuic`), — без секретов.
 String? get scheme;
/// Create a copy of EntryFailure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EntryFailureCopyWith<EntryFailure> get copyWith => _$EntryFailureCopyWithImpl<EntryFailure>(this as EntryFailure, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as EntryFailure;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EntryFailure&&(identical(other.position, _this.position) || other.position == _this.position)&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.scheme, _this.scheme) || other.scheme == _this.scheme));
}


@override
int get hashCode {
  final _this = this as EntryFailure;
  return Object.hash(runtimeType,_this.position,_this.reason,_this.scheme);
}

@override
String toString() {
  final _this = this as EntryFailure;
  return 'EntryFailure(position: ${_this.position}, reason: ${_this.reason}, scheme: ${_this.scheme})';
}


}

/// @nodoc
abstract mixin class $EntryFailureCopyWith<$Res>  {
  factory $EntryFailureCopyWith(EntryFailure value, $Res Function(EntryFailure) _then) = _$EntryFailureCopyWithImpl;
@useResult
$Res call({
 int position, EntryFailureReason reason, String? scheme
});




}
/// @nodoc
class _$EntryFailureCopyWithImpl<$Res>
    implements $EntryFailureCopyWith<$Res> {
  _$EntryFailureCopyWithImpl(this._self, this._then);

  final EntryFailure _self;
  final $Res Function(EntryFailure) _then;

/// Create a copy of EntryFailure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? position = null,Object? reason = null,Object? scheme = freezed,}) {
  return _then(EntryFailure(
position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as EntryFailureReason,scheme: freezed == scheme ? _self.scheme : scheme // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [EntryFailure].
extension EntryFailurePatterns on EntryFailure {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EntryFailure value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EntryFailure() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EntryFailure value)  $default,){
final _that = this;
switch (_that) {
case _EntryFailure():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EntryFailure value)?  $default,){
final _that = this;
switch (_that) {
case _EntryFailure() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int position,  EntryFailureReason reason,  String? scheme)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EntryFailure() when $default != null:
return $default(_that.position,_that.reason,_that.scheme);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int position,  EntryFailureReason reason,  String? scheme)  $default,) {final _that = this;
switch (_that) {
case _EntryFailure():
return $default(_that.position,_that.reason,_that.scheme);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int position,  EntryFailureReason reason,  String? scheme)?  $default,) {final _that = this;
switch (_that) {
case _EntryFailure() when $default != null:
return $default(_that.position,_that.reason,_that.scheme);case _:
  return null;

}
}

}

/// @nodoc


class _EntryFailure implements EntryFailure {
  const _EntryFailure({required this.position, required this.reason, this.scheme});
  

/// Номер строки (с 1) или индекс элемента JSON-массива (с 1).
@override final  int position;
@override final  EntryFailureReason reason;
/// Схема ссылки, если её удалось понять (`tuic`), — без секретов.
@override final  String? scheme;

/// Create a copy of EntryFailure
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EntryFailureCopyWith<_EntryFailure> get copyWith => __$EntryFailureCopyWithImpl<_EntryFailure>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EntryFailure&&(identical(other.position, position) || other.position == position)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.scheme, scheme) || other.scheme == scheme));
}


@override
int get hashCode {
    return Object.hash(runtimeType,position,reason,scheme);
}

@override
String toString() {
    return 'EntryFailure(position: $position, reason: $reason, scheme: $scheme)';
}


}

/// @nodoc
abstract mixin class _$EntryFailureCopyWith<$Res> implements $EntryFailureCopyWith<$Res> {
  factory _$EntryFailureCopyWith(_EntryFailure value, $Res Function(_EntryFailure) _then) = __$EntryFailureCopyWithImpl;
@override @useResult
$Res call({
 int position, EntryFailureReason reason, String? scheme
});




}
/// @nodoc
class __$EntryFailureCopyWithImpl<$Res>
    implements _$EntryFailureCopyWith<$Res> {
  __$EntryFailureCopyWithImpl(this._self, this._then);

  final _EntryFailure _self;
  final $Res Function(_EntryFailure) _then;

/// Create a copy of EntryFailure
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? position = null,Object? reason = null,Object? scheme = freezed,}) {
  return _then(_EntryFailure(
position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as EntryFailureReason,scheme: freezed == scheme ? _self.scheme : scheme // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$ParsedSubscription {

 SubscriptionFormat get format; List<SubscriptionEntry> get entries; List<EntryFailure> get failures;/// Сколько полных дубликатов (тот же стабильный ключ) отброшено.
 int get duplicatesRemoved;
/// Create a copy of ParsedSubscription
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ParsedSubscriptionCopyWith<ParsedSubscription> get copyWith => _$ParsedSubscriptionCopyWithImpl<ParsedSubscription>(this as ParsedSubscription, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ParsedSubscription;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ParsedSubscription&&(identical(other.format, _this.format) || other.format == _this.format)&&const DeepCollectionEquality().equals(other.entries, _this.entries)&&const DeepCollectionEquality().equals(other.failures, _this.failures)&&(identical(other.duplicatesRemoved, _this.duplicatesRemoved) || other.duplicatesRemoved == _this.duplicatesRemoved));
}


@override
int get hashCode {
  final _this = this as ParsedSubscription;
  return Object.hash(runtimeType,_this.format,const DeepCollectionEquality().hash(_this.entries),const DeepCollectionEquality().hash(_this.failures),_this.duplicatesRemoved);
}

@override
String toString() {
  final _this = this as ParsedSubscription;
  return 'ParsedSubscription(format: ${_this.format}, entries: ${_this.entries}, failures: ${_this.failures}, duplicatesRemoved: ${_this.duplicatesRemoved})';
}


}

/// @nodoc
abstract mixin class $ParsedSubscriptionCopyWith<$Res>  {
  factory $ParsedSubscriptionCopyWith(ParsedSubscription value, $Res Function(ParsedSubscription) _then) = _$ParsedSubscriptionCopyWithImpl;
@useResult
$Res call({
 SubscriptionFormat format, List<SubscriptionEntry> entries, List<EntryFailure> failures, int duplicatesRemoved
});




}
/// @nodoc
class _$ParsedSubscriptionCopyWithImpl<$Res>
    implements $ParsedSubscriptionCopyWith<$Res> {
  _$ParsedSubscriptionCopyWithImpl(this._self, this._then);

  final ParsedSubscription _self;
  final $Res Function(ParsedSubscription) _then;

/// Create a copy of ParsedSubscription
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? format = null,Object? entries = null,Object? failures = null,Object? duplicatesRemoved = null,}) {
  return _then(ParsedSubscription(
format: null == format ? _self.format : format // ignore: cast_nullable_to_non_nullable
as SubscriptionFormat,entries: null == entries ? _self.entries : entries // ignore: cast_nullable_to_non_nullable
as List<SubscriptionEntry>,failures: null == failures ? _self.failures : failures // ignore: cast_nullable_to_non_nullable
as List<EntryFailure>,duplicatesRemoved: null == duplicatesRemoved ? _self.duplicatesRemoved : duplicatesRemoved // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ParsedSubscription].
extension ParsedSubscriptionPatterns on ParsedSubscription {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ParsedSubscription value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ParsedSubscription() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ParsedSubscription value)  $default,){
final _that = this;
switch (_that) {
case _ParsedSubscription():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ParsedSubscription value)?  $default,){
final _that = this;
switch (_that) {
case _ParsedSubscription() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SubscriptionFormat format,  List<SubscriptionEntry> entries,  List<EntryFailure> failures,  int duplicatesRemoved)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ParsedSubscription() when $default != null:
return $default(_that.format,_that.entries,_that.failures,_that.duplicatesRemoved);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SubscriptionFormat format,  List<SubscriptionEntry> entries,  List<EntryFailure> failures,  int duplicatesRemoved)  $default,) {final _that = this;
switch (_that) {
case _ParsedSubscription():
return $default(_that.format,_that.entries,_that.failures,_that.duplicatesRemoved);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SubscriptionFormat format,  List<SubscriptionEntry> entries,  List<EntryFailure> failures,  int duplicatesRemoved)?  $default,) {final _that = this;
switch (_that) {
case _ParsedSubscription() when $default != null:
return $default(_that.format,_that.entries,_that.failures,_that.duplicatesRemoved);case _:
  return null;

}
}

}

/// @nodoc


class _ParsedSubscription extends ParsedSubscription {
  const _ParsedSubscription({required this.format, required  List<SubscriptionEntry> entries,  List<EntryFailure> failures = const <EntryFailure>[], this.duplicatesRemoved = 0}): _entries = entries,_failures = failures,super._();
  

@override final  SubscriptionFormat format;
 final  List<SubscriptionEntry> _entries;
@override List<SubscriptionEntry> get entries {
  if (_entries is EqualUnmodifiableListView) return _entries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_entries);
}

 final  List<EntryFailure> _failures;
@override@JsonKey() List<EntryFailure> get failures {
  if (_failures is EqualUnmodifiableListView) return _failures;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_failures);
}

/// Сколько полных дубликатов (тот же стабильный ключ) отброшено.
@override@JsonKey() final  int duplicatesRemoved;

/// Create a copy of ParsedSubscription
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ParsedSubscriptionCopyWith<_ParsedSubscription> get copyWith => __$ParsedSubscriptionCopyWithImpl<_ParsedSubscription>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ParsedSubscription&&(identical(other.format, format) || other.format == format)&&const DeepCollectionEquality().equals(other.entries, _entries)&&const DeepCollectionEquality().equals(other.failures, _failures)&&(identical(other.duplicatesRemoved, duplicatesRemoved) || other.duplicatesRemoved == duplicatesRemoved));
}


@override
int get hashCode {
    return Object.hash(runtimeType,format,const DeepCollectionEquality().hash(_entries),const DeepCollectionEquality().hash(_failures),duplicatesRemoved);
}

@override
String toString() {
    return 'ParsedSubscription(format: $format, entries: $entries, failures: $failures, duplicatesRemoved: $duplicatesRemoved)';
}


}

/// @nodoc
abstract mixin class _$ParsedSubscriptionCopyWith<$Res> implements $ParsedSubscriptionCopyWith<$Res> {
  factory _$ParsedSubscriptionCopyWith(_ParsedSubscription value, $Res Function(_ParsedSubscription) _then) = __$ParsedSubscriptionCopyWithImpl;
@override @useResult
$Res call({
 SubscriptionFormat format, List<SubscriptionEntry> entries, List<EntryFailure> failures, int duplicatesRemoved
});




}
/// @nodoc
class __$ParsedSubscriptionCopyWithImpl<$Res>
    implements _$ParsedSubscriptionCopyWith<$Res> {
  __$ParsedSubscriptionCopyWithImpl(this._self, this._then);

  final _ParsedSubscription _self;
  final $Res Function(_ParsedSubscription) _then;

/// Create a copy of ParsedSubscription
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? format = null,Object? entries = null,Object? failures = null,Object? duplicatesRemoved = null,}) {
  return _then(_ParsedSubscription(
format: null == format ? _self.format : format // ignore: cast_nullable_to_non_nullable
as SubscriptionFormat,entries: null == entries ? _self._entries : entries // ignore: cast_nullable_to_non_nullable
as List<SubscriptionEntry>,failures: null == failures ? _self._failures : failures // ignore: cast_nullable_to_non_nullable
as List<EntryFailure>,duplicatesRemoved: null == duplicatesRemoved ? _self.duplicatesRemoved : duplicatesRemoved // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
