import 'package:flutter/material.dart';
import 'models/post.dart';
import 'repository/post_repository.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter CRUD (GET, POST, PUT, DELETE)',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const PostsPage(),
    );
  }
}

class PostsPage extends StatefulWidget {
  const PostsPage({super.key});

  @override
  State<PostsPage> createState() => _PostsPageState();
}

class _PostsPageState extends State<PostsPage> {
  final PostRepository _repository = PostRepository();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();

  List<Post> _posts = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isMutating = false;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _loadPosts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final fetchedPosts = await _repository.fetchPosts();
      if (!mounted) return;
      setState(() {
        _posts = fetchedPosts;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openPostDialog({Post? existingPost, int? index}) async {
    final isEditing = existingPost != null;
    _titleController.text = existingPost?.title ?? '';
    _bodyController.text = existingPost?.body ?? '';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isEditing ? 'Edit Post #${existingPost.id}' : 'New Post'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'Enter post title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _bodyController,
                maxLines: 3,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Body',
                  hintText: 'Write your post content...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final title = _titleController.text.trim();
                final body = _bodyController.text.trim();

                if (title.isEmpty || body.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter both a title and a body.'),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext);
                if (isEditing && index != null) {
                  _updateExistingPost(
                    existingPost: existingPost,
                    index: index,
                    title: title,
                    body: body,
                  );
                } else {
                  _sendPost(title: title, body: body);
                }
              },
              child: Text(isEditing ? 'Update' : 'Send'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _sendPost({
    required String title,
    required String body,
  }) async {
    setState(() {
      _isMutating = true;
    });

    final newPost = Post(
      userId: 1,
      title: title,
      body: body,
    );

    try {
      final createdPost = await _repository.createPost(newPost);
      _titleController.clear();
      _bodyController.clear();

      if (!mounted) return;
      setState(() {
        _posts.insert(0, createdPost);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Success! Created post ID: ${createdPost.id}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error creating post'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isMutating = false;
        });
      }
    }
  }

  Future<void> _updateExistingPost({
    required Post existingPost,
    required int index,
    required String title,
    required String body,
  }) async {
    setState(() {
      _isMutating = true;
    });

    final updatedPayload = Post(
      id: existingPost.id,
      userId: existingPost.userId,
      title: title,
      body: body,
    );

    try {
      final updatedPost = await _repository.updatePost(updatedPayload);
      _titleController.clear();
      _bodyController.clear();

      if (!mounted) return;
      setState(() {
        _posts[index] = updatedPost;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Updated post #${updatedPost.id}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error updating post'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isMutating = false;
        });
      }
    }
  }

  Future<void> _deletePostAt(int index) async {
    final post = _posts[index];
    if (post.id == null) return;

    setState(() {
      _isMutating = true;
    });

    try {
      await _repository.deletePost(post.id!);

      if (!mounted) return;
      setState(() {
        _posts.removeAt(index);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted post #${post.id}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error deleting post'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isMutating = false;
        });
      }
    }
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Error: $_errorMessage', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadPosts,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPosts,
      child: ListView.builder(
        itemCount: _posts.length,
        itemBuilder: (context, index) {
          final post = _posts[index];
          return ListTile(
            leading: post.id != null
                ? CircleAvatar(child: Text('${post.id}'))
                : null,
            title: Text(post.title),
            subtitle: Text(post.body),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: 'Edit Post',
                  onPressed: _isMutating
                      ? null
                      : () => _openPostDialog(existingPost: post, index: index),
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Delete Post',
                  onPressed: _isMutating ? null : () => _deletePostAt(index),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Posts (GET, POST, PUT, DELETE)'),
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: _isMutating ? null : () => _openPostDialog(),
        tooltip: 'Create Post',
        child: _isMutating
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add),
      ),
    );
  }
}