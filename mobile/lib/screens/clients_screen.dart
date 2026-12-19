import 'package:flutter/material.dart';

import '../services/api.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key, required this.api});

  final Api api;

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  late Future<List<ClientRecord>> _clients = _load();

  Future<List<ClientRecord>> _load() async {
    final rows = await widget.api.call('GET', '/clients') as List<dynamic>;
    return rows
        .map(
          (row) =>
              ClientRecord(row['name'] as String, row['reference']?.toString()),
        )
        .toList();
  }

  void _refresh() => setState(() => _clients = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Clients'),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Reload clients',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<ClientRecord>>(
        future: _clients,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    TextButton(
                      onPressed: _refresh,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }
          final clients = snapshot.data!;
          if (clients.isEmpty) {
            return const Center(child: Text('No clients have been added yet.'));
          }
          return ListView.separated(
            itemCount: clients.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final client = clients[index];
              return ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(client.name),
                subtitle: client.reference == null
                    ? null
                    : Text(client.reference!),
              );
            },
          );
        },
      ),
    );
  }
}

class ClientRecord {
  const ClientRecord(this.name, this.reference);

  final String name;
  final String? reference;
}
