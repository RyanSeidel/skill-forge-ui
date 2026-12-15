/// Correct out of total, for a skill, domain or topic.
class Stat {
  int correct = 0;
  int total = 0;
  double get percent => total == 0 ? 0 : correct / total;

  /// 10 points per correct answer.
  int get points => correct * 10;
  int get possible => total * 10;
}
