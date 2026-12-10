import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:seaward/data/models/article_model.dart';
import 'package:seaward/data/services/firestore_service.dart';

abstract class IArticleRepository {
  Stream<List<ArticleModel>> getArticles({String? category});
  Future<void> seedInitialArticlesIfEmpty();
}

class ArticleRepository implements IArticleRepository {
  final IFirestoreService _firestoreService;

  ArticleRepository({IFirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  @override
  Stream<List<ArticleModel>> getArticles({String? category}) async* {
    List<ArticleModel> fallbackList = [];
    try {
      final jsonStr = await rootBundle.loadString('assets/data/seed_articles.json');
      final List<dynamic> list = jsonDecode(jsonStr);
      fallbackList = list.map((item) => ArticleModel.fromJson(item)).toList();
      if (category != null && category.isNotEmpty && category != 'semua') {
        fallbackList = fallbackList.where((a) => a.kategori == category).toList();
      }
    } catch (_) {}

    if (fallbackList.isNotEmpty) {
      yield fallbackList;
    }

    try {
      await for (final firestoreList in _firestoreService.getArticlesStream(category: category)) {
        if (firestoreList.isNotEmpty) {
          yield firestoreList;
        } else if (fallbackList.isNotEmpty) {
          yield fallbackList;
        }
      }
    } catch (_) {
      if (fallbackList.isNotEmpty) {
        yield fallbackList;
      }
    }
  }

  @override
  Future<void> seedInitialArticlesIfEmpty() async {
    try {
      // Cek terlebih dahulu agar tidak menimpa artikel yang sudah ada/diedit di Firestore
      final existing = await _firestoreService
          .getArticlesStream()
          .first
          .timeout(const Duration(seconds: 4));
      if (existing.isNotEmpty) return;

      final jsonStr = await rootBundle.loadString('assets/data/seed_articles.json');
      final List<dynamic> list = jsonDecode(jsonStr);
      final articles = list.map((item) => ArticleModel.fromJson(item)).toList();

      for (final article in articles) {
        await _firestoreService.createArticle(article);
      }
    } catch (_) {}
  }
}
