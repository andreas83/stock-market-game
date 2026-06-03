// Plain data models mirroring the Nitro API responses.
// All monetary fields are integer cents.

class User {
  final int id;
  final String email;
  final String username;
  final String displayName;
  final int cashCents;
  final String? avatarUrl;
  final String? bio;

  User({
    required this.id,
    required this.email,
    required this.username,
    required this.displayName,
    required this.cashCents,
    this.avatarUrl,
    this.bio,
  });

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'] as int,
        email: j['email'] as String,
        username: j['username'] as String,
        displayName: j['displayName'] as String,
        cashCents: j['cashCents'] as int,
        avatarUrl: j['avatarUrl'] as String?,
        bio: j['bio'] as String?,
      );
}

class Company {
  final int id;
  final String ticker;
  final String name;
  final String? sector;
  final String? description;
  final int lastPriceCents;
  final double dayChangeFraction;

  Company({
    required this.id,
    required this.ticker,
    required this.name,
    this.sector,
    this.description,
    required this.lastPriceCents,
    this.dayChangeFraction = 0,
  });

  factory Company.fromJson(Map<String, dynamic> j) => Company(
        id: j['id'] as int,
        ticker: j['ticker'] as String,
        name: j['name'] as String,
        sector: j['sector'] as String?,
        description: j['description'] as String?,
        lastPriceCents: j['lastPriceCents'] as int,
        dayChangeFraction: (j['dayChangeFraction'] as num?)?.toDouble() ?? 0,
      );
}

class PricePoint {
  final int timeSeconds;
  final int priceCents;

  PricePoint({required this.timeSeconds, required this.priceCents});

  factory PricePoint.fromJson(Map<String, dynamic> j) => PricePoint(
        timeSeconds: j['time'] as int,
        priceCents: j['priceCents'] as int,
      );
}

class Holding {
  final int companyId;
  final String ticker;
  final String name;
  final int quantity;
  final int avgCostCents;
  final int priceCents;
  final int marketValueCents;
  final int unrealisedCents;
  final double unrealisedFraction;

  Holding({
    required this.companyId,
    required this.ticker,
    required this.name,
    required this.quantity,
    required this.avgCostCents,
    required this.priceCents,
    required this.marketValueCents,
    required this.unrealisedCents,
    required this.unrealisedFraction,
  });

  factory Holding.fromJson(Map<String, dynamic> j) => Holding(
        companyId: j['companyId'] as int,
        ticker: j['ticker'] as String,
        name: j['name'] as String,
        quantity: j['quantity'] as int,
        avgCostCents: j['avgCostCents'] as int,
        priceCents: j['priceCents'] as int,
        marketValueCents: j['marketValueCents'] as int,
        unrealisedCents: j['unrealisedCents'] as int,
        unrealisedFraction: (j['unrealisedFraction'] as num).toDouble(),
      );
}

class Portfolio {
  final int cashCents;
  final int positionsValueCents;
  final int equityCents;
  final List<Holding> holdings;

  Portfolio({
    required this.cashCents,
    required this.positionsValueCents,
    required this.equityCents,
    required this.holdings,
  });

  factory Portfolio.fromJson(Map<String, dynamic> j) => Portfolio(
        cashCents: j['cashCents'] as int,
        positionsValueCents: j['positionsValueCents'] as int,
        equityCents: j['equityCents'] as int,
        holdings: (j['holdings'] as List)
            .map((e) => Holding.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class TxRecord {
  final int id;
  final String side;
  final int quantity;
  final int priceCents;
  final int totalCents;
  final int createdAt;
  final String ticker;
  final String name;

  TxRecord({
    required this.id,
    required this.side,
    required this.quantity,
    required this.priceCents,
    required this.totalCents,
    required this.createdAt,
    required this.ticker,
    required this.name,
  });

  factory TxRecord.fromJson(Map<String, dynamic> j) => TxRecord(
        id: j['id'] as int,
        side: j['side'] as String,
        quantity: j['quantity'] as int,
        priceCents: j['priceCents'] as int,
        totalCents: j['totalCents'] as int,
        createdAt: j['createdAt'] as int,
        ticker: j['ticker'] as String,
        name: j['name'] as String,
      );
}

class LeaderboardEntry {
  final int rank;
  final String username;
  final String displayName;
  final int cashCents;
  final int positionsValueCents;
  final int equityCents;

  LeaderboardEntry({
    required this.rank,
    required this.username,
    required this.displayName,
    required this.cashCents,
    required this.positionsValueCents,
    required this.equityCents,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
        rank: j['rank'] as int,
        username: j['username'] as String,
        displayName: j['displayName'] as String,
        cashCents: j['cashCents'] as int,
        positionsValueCents: j['positionsValueCents'] as int,
        equityCents: j['equityCents'] as int,
      );
}
