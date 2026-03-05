const String kBaseUrl = "https://news-api-production-1fe4.up.railway.app/api";

Uri u(String path, [Map<String, dynamic>? q]) {
  return Uri.parse("$kBaseUrl$path").replace(
    queryParameters: q?.map((k, v) => MapEntry(k, v.toString())),
  );
}