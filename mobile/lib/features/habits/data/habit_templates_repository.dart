import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/core/api/dio_provider.dart';
import 'package:upfler_mobile/core/api/endpoints.dart';
import 'package:upfler_mobile/core/api/path_segment.dart';
import 'package:upfler_mobile/core/api/page.dart';
import 'package:upfler_mobile/features/habits/models/habit_template.dart';
import 'package:upfler_mobile/features/habits/models/habit_template_create.dart';
import 'package:upfler_mobile/features/profile/models/follow_list_item.dart';

class HabitTemplatesRepository {
  HabitTemplatesRepository(this._dio);

  final Dio _dio;

  Future<Page<HabitTemplate>> fetch({
    String? categoryId,
    String? searchQuery,
    int? page,
    int? size,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.habitsTemplates,
      queryParameters: {
        'category_id': ?categoryId,
        'search_query': ?searchQuery,
        'page': ?page,
        'size': ?size,
      },
    );
    return Page.fromJson(res.data!, HabitTemplate.fromJson);
  }

  Future<HabitTemplateCreated> create(HabitTemplateCreate request) async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.habitsTemplates,
      data: request.toJson(),
    );
    return HabitTemplateCreated.fromJson(res.data!);
  }

  Future<Page<HabitTemplate>> fetchMine({int? page, int? size}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.habitsTemplatesMe,
      queryParameters: {'page': ?page, 'size': ?size},
    );
    return Page.fromJson(res.data!, HabitTemplate.fromJson);
  }

  Future<List<HabitTemplate>> fetchSuggested({required int size}) async {
    final res = await _dio.get<List<dynamic>>(
      Endpoints.habitsTemplatesSuggested,
      queryParameters: {'size': size},
    );
    return [
      for (final j in res.data!)
        HabitTemplate.fromJson(j as Map<String, dynamic>),
    ];
  }

  Future<Page<FollowListItem>> fetchPeople(
    String templateId, {
    required int page,
    required int size,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '${Endpoints.habitsTemplates}/${pathSegment(templateId)}/people',
      queryParameters: {'page': page, 'size': size},
    );
    return Page.fromJson(res.data!, FollowListItem.fromJson);
  }

  Future<HabitTemplate> fetchOne(String templateId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '${Endpoints.habitsTemplates}/${pathSegment(templateId)}',
    );
    return HabitTemplate.fromJson(res.data!);
  }
}

final habitTemplatesRepositoryProvider = Provider<HabitTemplatesRepository>(
  (ref) => HabitTemplatesRepository(ref.watch(dioProvider)),
);
