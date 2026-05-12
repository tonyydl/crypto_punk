// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'coin_detail_provider.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$CoinDetailState {
  List<KLineEntity> get klineData => throw _privateConstructorUsedError;
  CoinDetailRange get selectedRange => throw _privateConstructorUsedError;
  bool get isLoading => throw _privateConstructorUsedError;
  String? get error => throw _privateConstructorUsedError;

  /// Create a copy of CoinDetailState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CoinDetailStateCopyWith<CoinDetailState> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CoinDetailStateCopyWith<$Res> {
  factory $CoinDetailStateCopyWith(
    CoinDetailState value,
    $Res Function(CoinDetailState) then,
  ) = _$CoinDetailStateCopyWithImpl<$Res, CoinDetailState>;
  @useResult
  $Res call({
    List<KLineEntity> klineData,
    CoinDetailRange selectedRange,
    bool isLoading,
    String? error,
  });
}

/// @nodoc
class _$CoinDetailStateCopyWithImpl<$Res, $Val extends CoinDetailState>
    implements $CoinDetailStateCopyWith<$Res> {
  _$CoinDetailStateCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CoinDetailState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? klineData = null,
    Object? selectedRange = null,
    Object? isLoading = null,
    Object? error = freezed,
  }) {
    return _then(
      _value.copyWith(
            klineData: null == klineData
                ? _value.klineData
                : klineData // ignore: cast_nullable_to_non_nullable
                      as List<KLineEntity>,
            selectedRange: null == selectedRange
                ? _value.selectedRange
                : selectedRange // ignore: cast_nullable_to_non_nullable
                      as CoinDetailRange,
            isLoading: null == isLoading
                ? _value.isLoading
                : isLoading // ignore: cast_nullable_to_non_nullable
                      as bool,
            error: freezed == error
                ? _value.error
                : error // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CoinDetailStateImplCopyWith<$Res>
    implements $CoinDetailStateCopyWith<$Res> {
  factory _$$CoinDetailStateImplCopyWith(
    _$CoinDetailStateImpl value,
    $Res Function(_$CoinDetailStateImpl) then,
  ) = __$$CoinDetailStateImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    List<KLineEntity> klineData,
    CoinDetailRange selectedRange,
    bool isLoading,
    String? error,
  });
}

/// @nodoc
class __$$CoinDetailStateImplCopyWithImpl<$Res>
    extends _$CoinDetailStateCopyWithImpl<$Res, _$CoinDetailStateImpl>
    implements _$$CoinDetailStateImplCopyWith<$Res> {
  __$$CoinDetailStateImplCopyWithImpl(
    _$CoinDetailStateImpl _value,
    $Res Function(_$CoinDetailStateImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CoinDetailState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? klineData = null,
    Object? selectedRange = null,
    Object? isLoading = null,
    Object? error = freezed,
  }) {
    return _then(
      _$CoinDetailStateImpl(
        klineData: null == klineData
            ? _value._klineData
            : klineData // ignore: cast_nullable_to_non_nullable
                  as List<KLineEntity>,
        selectedRange: null == selectedRange
            ? _value.selectedRange
            : selectedRange // ignore: cast_nullable_to_non_nullable
                  as CoinDetailRange,
        isLoading: null == isLoading
            ? _value.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        error: freezed == error
            ? _value.error
            : error // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$CoinDetailStateImpl implements _CoinDetailState {
  const _$CoinDetailStateImpl({
    final List<KLineEntity> klineData = const [],
    this.selectedRange = CoinDetailRange.day7,
    this.isLoading = false,
    this.error,
  }) : _klineData = klineData;

  final List<KLineEntity> _klineData;
  @override
  @JsonKey()
  List<KLineEntity> get klineData {
    if (_klineData is EqualUnmodifiableListView) return _klineData;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_klineData);
  }

  @override
  @JsonKey()
  final CoinDetailRange selectedRange;
  @override
  @JsonKey()
  final bool isLoading;
  @override
  final String? error;

  @override
  String toString() {
    return 'CoinDetailState(klineData: $klineData, selectedRange: $selectedRange, isLoading: $isLoading, error: $error)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CoinDetailStateImpl &&
            const DeepCollectionEquality().equals(
              other._klineData,
              _klineData,
            ) &&
            (identical(other.selectedRange, selectedRange) ||
                other.selectedRange == selectedRange) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.error, error) || other.error == error));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    const DeepCollectionEquality().hash(_klineData),
    selectedRange,
    isLoading,
    error,
  );

  /// Create a copy of CoinDetailState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CoinDetailStateImplCopyWith<_$CoinDetailStateImpl> get copyWith =>
      __$$CoinDetailStateImplCopyWithImpl<_$CoinDetailStateImpl>(
        this,
        _$identity,
      );
}

abstract class _CoinDetailState implements CoinDetailState {
  const factory _CoinDetailState({
    final List<KLineEntity> klineData,
    final CoinDetailRange selectedRange,
    final bool isLoading,
    final String? error,
  }) = _$CoinDetailStateImpl;

  @override
  List<KLineEntity> get klineData;
  @override
  CoinDetailRange get selectedRange;
  @override
  bool get isLoading;
  @override
  String? get error;

  /// Create a copy of CoinDetailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CoinDetailStateImplCopyWith<_$CoinDetailStateImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
