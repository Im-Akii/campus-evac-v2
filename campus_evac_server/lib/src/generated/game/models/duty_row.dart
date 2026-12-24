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

/// A line of the duty board in the staff room, as the evacuee sees it.
abstract class DutyRow
    implements _is.SerializableModel, _is.ProtocolSerialization {
  DutyRow._({
    required this.person,
    required this.job,
    required this.needs,
  });

  factory DutyRow({
    required String person,
    required String job,
    required List<String> needs,
  }) = _DutyRowImpl;

  factory DutyRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return DutyRow(
      person: jsonSerialization['person'] as String,
      job: jsonSerialization['job'] as String,
      needs: _idbngs9t.Protocol().deserialize<List<String>>(
        jsonSerialization['needs'],
      ),
    );
  }

  String person;

  String job;

  /// What somebody needs for that job.
  List<String> needs;

  /// Returns a shallow copy of this [DutyRow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DutyRow copyWith({
    String? person,
    String? job,
    List<String>? needs,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DutyRow',
      'person': person,
      'job': job,
      'needs': needs.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DutyRow',
      'person': person,
      'job': job,
      'needs': needs.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _DutyRowImpl extends DutyRow {
  _DutyRowImpl({
    required String person,
    required String job,
    required List<String> needs,
  }) : super._(
         person: person,
         job: job,
         needs: needs,
       );

  /// Returns a shallow copy of this [DutyRow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DutyRow copyWith({
    String? person,
    String? job,
    List<String>? needs,
  }) {
    return DutyRow(
      person: person ?? this.person,
      job: job ?? this.job,
      needs: needs ?? this.needs.map((e0) => e0).toList(),
    );
  }
}
