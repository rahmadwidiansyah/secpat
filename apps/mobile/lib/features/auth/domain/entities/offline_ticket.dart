import 'package:equatable/equatable.dart';

sealed class OfflineTicketResult extends Equatable {
  const OfflineTicketResult();

  @override
  List<Object?> get props => [];
}

class ValidOfflineTicket extends OfflineTicketResult {
  final String ticket;
  final DateTime expiry;

  const ValidOfflineTicket(this.ticket, this.expiry);

  @override
  List<Object?> get props => [ticket, expiry];
}

class ExpiredOfflineTicket extends OfflineTicketResult {
  const ExpiredOfflineTicket();

  @override
  List<Object?> get props => [];
}

class NoOfflineTicket extends OfflineTicketResult {
  const NoOfflineTicket();

  @override
  List<Object?> get props => [];
}

// Convenience constructors
extension OfflineTicketResultConstructors on OfflineTicketResult {
  static OfflineTicketResult valid(String ticket, DateTime expiry) =>
      ValidOfflineTicket(ticket, expiry);

  static OfflineTicketResult expired() => const ExpiredOfflineTicket();

  static OfflineTicketResult none() => const NoOfflineTicket();
}