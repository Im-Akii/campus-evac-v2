/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:campus_evac_server/src/generated/protocol.dart' as _idbngs9t;
import 'package:serverpod/serverpod.dart' as _is;

/// What one account may use, as the warden sees it.
abstract class AccountRow
    implements _is.SerializableModel, _is.ProtocolSerialization {
  AccountRow._({
    required this.person,
    required this.allowed,
  });

  factory AccountRow({
    required String person,
    required List<String> allowed,
  }) = _AccountRowImpl;

  factory AccountRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return AccountRow(
      person: jsonSerialization['person'] as String,
      allowed: _idbngs9t.Protocol().deserialize<List<String>>(
        jsonSerialization['allowed'],
      ),
    );
  }

  String person;

  List<String> allowed;

  /// Returns a shallow copy of this [AccountRow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AccountRow copyWith({
    String? person,
    List<String>? allowed,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AccountRow',
      'person': person,
      'allowed': allowed.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AccountRow',
      'person': person,
      'allowed': allowed.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _AccountRowImpl extends AccountRow {
  _AccountRowImpl({
    required String person,
    required List<String> allowed,
  }) : super._(
         person: person,
         allowed: allowed,
       );

  /// Returns a shallow copy of this [AccountRow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AccountRow copyWith({
    String? person,
    List<String>? allowed,
  }) {
    return AccountRow(
      person: person ?? this.person,
      allowed: allowed ?? this.allowed.map((e0) => e0).toList(),
    );
  }
}
