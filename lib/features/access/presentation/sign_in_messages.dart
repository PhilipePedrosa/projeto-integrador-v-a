const invalidPassword = 'A senha deve ter 6 números.';
const signInFailed = 'Não foi possível entrar. Tente de novo.';

String lockMessage(DateTime until, DateTime now) {
  final seconds = until.difference(now).inSeconds;
  final minutes = seconds <= 0
      ? 1
      : (seconds / Duration.secondsPerMinute).ceil();

  return 'Login bloqueado por 15 minutos após 5 tentativas erradas. '
      'Tente de novo em $minutes min.';
}
