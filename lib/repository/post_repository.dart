import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/post.dart';

class PostRepository {
  static const String _baseUrl = 'https://jsonplaceholder.typicode.com';

  final String? _bearerToken;
  final String? _apiKey;

  PostRepository({
    String? bearerToken,
    String? apiKey,
  })  : _bearerToken = bearerToken,
        _apiKey = apiKey;

  Map<String, String> _headers({bool includeJsonContentType = false}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (includeJsonContentType)
        'Content-Type': 'application/json; charset=UTF-8',
      if (_bearerToken != null && _bearerToken.isNotEmpty)
        'Authorization': 'Bearer $_bearerToken',
      if (_apiKey != null && _apiKey.isNotEmpty)
        'x-api-key': _apiKey,
    };
    return headers;
  }

  Future<List<Post>> fetchPosts() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/posts'),
      headers: _headers(),
    );

    if (response.statusCode == 200) {
      debugPrint(response.body);
      final List<dynamic> decodedList = jsonDecode(response.body) as List<dynamic>;
      return decodedList
          .map((item) => Post.fromJson(item as Map<String, dynamic>))
          .toList();
    } else {
      throw Exception('Failed to load posts (Status: ${response.statusCode})');
    }
  }

  Future<Post> createPost(Post post) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/posts'),
      headers: _headers(includeJsonContentType: true),
      body: jsonEncode(post.toJson()),
    );

    if (response.statusCode == 201) {
      return Post.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    } else {
      throw Exception('Failed to create post (Status: ${response.statusCode})');
    }
  }

  Future<Post> updatePost(Post post) async {
    if (post.id == null) {
      throw ArgumentError('Cannot update a post without an id.');
    }

    final response = await http.put(
      Uri.parse('$_baseUrl/posts/${post.id}'),
      headers: _headers(includeJsonContentType: true),
      body: jsonEncode(post.toJson(includeId: true)),
    );

    if (response.statusCode == 200) {
      return Post.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    } else {
      throw Exception('Failed to update post (Status: ${response.statusCode})');
    }
  }

  Future<void> deletePost(int id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/posts/$id'),
      headers: _headers(),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete post (Status: ${response.statusCode})');
    }
  }
}