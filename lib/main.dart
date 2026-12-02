import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'database_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  runApp(const MyApp());
}

// MAIN APP

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Javad Notepad',
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
      ),
      home: const HomePage(),
    );
  }
}

// HOME PAGE

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {

  List<Map<String, dynamic>> notes = [];

  @override
  void initState() {
    super.initState();
    loadNotes();
  }

  Future<void> loadNotes() async {
    final data = await DatabaseHelper.instance.getNotes();

    if (!mounted) return;

    setState(() {
      notes = data;
    });
  }

  Future<void> openAddNote() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NoteEditorPage(),
      ),
    );

    if (result == true) {
      loadNotes();
    }
  }

  Future<void> openNote(Map<String, dynamic> note) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NoteDetailsPage(note: note),
      ),
    );

    if (result == true) {
      loadNotes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Javad Notepad'),
        actions: [
          IconButton(
            onPressed: openAddNote,
            icon: const Icon(Icons.add),
          ),
        ],
      ),

      body: notes.isEmpty
          ? const Center(
              child: Text(
                'List is empty',
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.grey,
                ),
              ),
            )
          : ListView.builder(
              itemCount: notes.length,
              itemBuilder: (context, index) {
                return Card(
                  margin: const EdgeInsets.all(10),

                  child: ListTile(
                    title: Text(notes[index]['title']),

                    onTap: () {
                      openNote(notes[index]);
                    },
                  ),
                );
              },
            ),
    );
  }
}

// NOTE DETAILS PAGE

class NoteDetailsPage extends StatefulWidget {
  final Map<String, dynamic> note;

  const NoteDetailsPage({
    super.key,
    required this.note,
  });

  @override
  State<NoteDetailsPage> createState() =>
      _NoteDetailsPageState();
}

class _NoteDetailsPageState extends State<NoteDetailsPage> {

  late Map<String, dynamic> currentNote;

  @override
  void initState() {
    super.initState();
    currentNote = widget.note;
  }

  // EDIT NOTE

  Future<void> editNote() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NoteEditorPage(
          note: currentNote,
        ),
      ),
    );

    if (result is Map<String, dynamic>) {
      setState(() {
        currentNote = result;
      });
    }
  }

  // DELETE NOTE

  Future<void> deleteNote() async {

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Note'),

          content: const Text(
            'Are you sure you want to delete this note?',
          ),

          actions: [

            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('No'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Yes'),
            ),

          ],
        );
      },
    );

    if (confirm == true) {

      await DatabaseHelper.instance.deleteNote(
        currentNote['id'],
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Note'),

        actions: [

          IconButton(
            onPressed: editNote,
            icon: const Icon(Icons.edit),
          ),

          IconButton(
            onPressed: deleteNote,
            icon: const Icon(Icons.delete),
          ),

        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            Text(
              currentNote['title'],
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            Text(
              currentNote['description'],
              style: const TextStyle(
                fontSize: 18,
              ),
            ),

          ],
        ),
      ),
    );
  }
}

// ADD AND EDIT NOTE PAGE

class NoteEditorPage extends StatefulWidget {

  final Map<String, dynamic>? note;

  const NoteEditorPage({
    super.key,
    this.note,
  });

  @override
  State<NoteEditorPage> createState() =>
      _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();

    if (widget.note != null) {
      titleController.text = widget.note!['title'];
      descriptionController.text =
          widget.note!['description'];
    }
  }

  // SAVE NOTE

  Future<void> saveNote() async {

    String title = titleController.text.trim();
    String description = descriptionController.text.trim();

    if (title.isEmpty || description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields'),
        ),
      );
      return;
    }

    try {

      if (widget.note == null) {

        // ADD NEW NOTE

        await DatabaseHelper.instance.insertNote({
          'title': title,
          'description': description,
          'created_at': DateTime.now().toIso8601String(),
        });

        if (!mounted) return;

        Navigator.pop(context, true);

      } else {

        // UPDATE EXISTING NOTE

        final updatedNote = {
          'title': title,
          'description': description,
          'created_at': widget.note!['created_at'],
        };

        await DatabaseHelper.instance.updateNote(
          widget.note!['id'],
          updatedNote,
        );

        if (!mounted) return;

        Navigator.pop(context, {
          'id': widget.note!['id'],
          ...updatedNote,
        });
      }

    } catch (e) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Database Error: $e'),
        ),
      );

      debugPrint('SAVE ERROR: $e');
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.note == null ? 'Add Note' : 'Edit Note',
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [

            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                hintText: 'Title...',
                border: UnderlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: descriptionController,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText: 'Description...',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: saveNote,
              child: const Text('Save'),
            ),

          ],
        ),
      ),
    );
  }
}