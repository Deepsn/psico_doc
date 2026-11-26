import 'analyzed_report.dart';

sealed class ClientFilter {
  const ClientFilter();

  const factory ClientFilter.all() = AllClients;
  const factory ClientFilter.withoutClient() = WithoutClient;
  const factory ClientFilter.single(String client) = SingleClient;

  bool matches(AnalyzedReport report);
}

class AllClients extends ClientFilter {
  const AllClients();

  @override
  bool matches(AnalyzedReport report) => true;

  @override
  bool operator ==(Object other) => other is AllClients;

  @override
  int get hashCode => (AllClients).hashCode;
}

class WithoutClient extends ClientFilter {
  const WithoutClient();

  @override
  bool matches(AnalyzedReport report) => report.client == null;

  @override
  bool operator ==(Object other) => other is WithoutClient;

  @override
  int get hashCode => (WithoutClient).hashCode;
}

class SingleClient extends ClientFilter {
  const SingleClient(this.client);

  final String client;

  @override
  bool matches(AnalyzedReport report) => report.client == client;

  @override
  bool operator ==(Object other) =>
      other is SingleClient && other.client == client;

  @override
  int get hashCode => client.hashCode;
}
