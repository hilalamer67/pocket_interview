/// How long any request to the server may take before we give up, so the
/// app never waits forever on a spinner.
const Duration serverTimeout = Duration(seconds: 15);

/// Shown when the server did not answer in time.
const String timeoutMessage = 'השרת לא עונה כרגע. נסו שוב בעוד רגע.';

/// Shown when there is no connection to the server.
const String noConnectionMessage =
    'אין חיבור לאינטרנט. בדקו את החיבור ונסו שוב.';

/// What kind of network failure an error is, read from its text. The
/// platforms report these only as text (SocketException, ClientException,
/// HandshakeException…), so this is the one place that reads it.
enum NetworkProblem {
  /// The device has no internet (no DNS, network unreachable).
  offline,

  /// The device is online but the server refused the connection.
  serverDown,

  /// Connecting took too long.
  connectTimeout,

  /// The connection broke in the middle of the request.
  interrupted,

  /// The secure (TLS) connection failed: certificate, clock, or a network
  /// that intercepts traffic.
  insecure,

  /// The server's project is paused (Supabase free plan, after a week
  /// without use).
  paused,

  /// The browser does not say why (web): offline, server down or blocked.
  unknownWeb,
}

/// The network problem behind [error], or null when it is not one.
NetworkProblem? networkProblemOf(Object error) {
  final t = error.toString().toLowerCase();
  bool has(List<String> words) => words.any(t.contains);
  if (has(['project paused', 'project is paused', 'status 540', '(540)'])) {
    return NetworkProblem.paused;
  }
  if (has([
    'handshakeexception',
    'certificate',
    'certificate_verify_failed',
    'tlsexception',
    'ssl',
    'err_cert',
  ])) {
    return NetworkProblem.insecure;
  }
  if (has([
    'failed host lookup',
    'no address associated',
    'network is unreachable',
    'nodename nor servname',
    'err_internet_disconnected',
    'err_name_not_resolved',
  ])) {
    return NetworkProblem.offline;
  }
  if (has(['connection refused', 'err_connection_refused'])) {
    return NetworkProblem.serverDown;
  }
  if (has(['connection timed out', 'err_connection_timed_out'])) {
    return NetworkProblem.connectTimeout;
  }
  if (has([
    'connection reset',
    'connection closed',
    'connection abort',
    'broken pipe',
    'err_connection_reset',
    'err_connection_closed',
    'err_empty_response',
  ])) {
    return NetworkProblem.interrupted;
  }
  if (has([
    'failed to fetch',
    'xmlhttprequest',
    'clientexception',
    'socketexception',
    'authretryablefetchexception',
  ])) {
    return NetworkProblem.unknownWeb;
  }
  return null;
}

/// True when [error] means the server could not be reached at all.
bool isConnectionError(Object error) => networkProblemOf(error) != null;
