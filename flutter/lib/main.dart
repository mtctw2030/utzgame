// 五子棋 Flutter 版主程式
// 純 Flutter 原生繪製（不用 WebView）：15 路棋盤、人機對戰／雙人對戰、
// 五連勝負判定、悔棋、重開、活三／死四提示、落子音效與震動回饋。
// 不使用任何第三方套件，只用 Flutter 內建函式庫。

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 棋盤路數：15 路（15x15 個交叉點）。
const int boardSize = 15;

/// 棋子代號：0 空、1 黑棋、2 白棋。
const int emptyCell = 0;
const int blackStone = 1;
const int whiteStone = 2;

/// 程式進入點。
void main() {
  runApp(const GomokuApp());
}

/// App 根元件：設定主題與首頁。
class GomokuApp extends StatelessWidget {
  const GomokuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '五子棋',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D5B)),
        useMaterial3: true,
      ),
      home: const GomokuPage(),
    );
  }
}

/// 一步棋的紀錄：座標與下棋方，悔棋與標記最後一手用。
class MoveRecord {
  const MoveRecord(this.row, this.col, this.player);

  /// 列（0～14，由上而下）。
  final int row;

  /// 行（0～14，由左而右）。
  final int col;

  /// 下棋方：blackStone 或 whiteStone。
  final int player;
}

/// 棋型判定結果：活三、死四等提示用。
class PatternResult {
  const PatternResult({
    required this.openThreeCount,
    required this.fourCount,
    required this.openFourCount,
  });

  /// 活三數量（兩端都開的三連）。
  final int openThreeCount;

  /// 死四／沖四數量（一端被擋的四連）。
  final int fourCount;

  /// 活四數量（兩端都開的四連，幾乎必勝）。
  final int openFourCount;
}

/// 遊戲主畫面。
class GomokuPage extends StatefulWidget {
  const GomokuPage({super.key});

  @override
  State<GomokuPage> createState() => _GomokuPageState();
}

class _GomokuPageState extends State<GomokuPage> {
  /// 棋盤狀態：board[row][col]，值為 emptyCell／blackStone／whiteStone。
  late List<List<int>> board;

  /// 目前輪到誰下：黑棋先行。
  int currentPlayer = blackStone;

  /// 落子歷史，悔棋與最後一手標記用。
  final List<MoveRecord> history = <MoveRecord>[];

  /// 勝方：0 表示尚未分出勝負。
  int winner = emptyCell;

  /// 獲勝五連的座標（畫紅線用），未獲勝時為空。
  List<MoveRecord> winLine = <MoveRecord>[];

  /// 是否人機對戰：true 時玩家執黑、電腦執白；false 為雙人對戰。
  bool vsComputer = true;

  /// 電腦是否正在思考（避免思考中玩家亂點）。
  bool computerThinking = false;

  /// 狀態提示文字（輪到誰、活三／死四警示、勝負）。
  String statusText = '黑棋先行，請落子';

  /// 黑白勝場數。
  int blackWins = 0;
  int whiteWins = 0;

  @override
  void initState() {
    super.initState();
    _resetBoard();
  }

  /// 重置棋盤（不清除勝場數）。
  void _resetBoard() {
    board = List<List<int>>.generate(
      boardSize,
      (_) => List<int>.filled(boardSize, emptyCell),
    );
    currentPlayer = blackStone;
    history.clear();
    winner = emptyCell;
    winLine = <MoveRecord>[];
    computerThinking = false;
    statusText = vsComputer ? '黑棋先行，請落子（你執黑）' : '黑棋先行，請落子';
  }

  /// 重新開始一局。
  void _restart() {
    setState(_resetBoard);
  }

  /// 切換模式（人機／雙人）並重新開始。
  void _setMode(bool value) {
    setState(() {
      vsComputer = value;
      _resetBoard();
    });
  }

  /// 玩家點擊棋盤：把點擊位置換算成最近的交叉點並落子。
  void _onBoardTap(TapDownDetails details, double boardPixels) {
    if (winner != emptyCell || computerThinking) {
      return;
    }
    if (vsComputer && currentPlayer != blackStone) {
      return; // 人機模式玩家只能下黑棋
    }
    // 棋盤邊距與格距，與繪圖邏輯保持一致
    final double margin = boardPixels * 0.04;
    final double cell = (boardPixels - margin * 2) / (boardSize - 1);
    final int col =
        ((details.localPosition.dx - margin) / cell).round().clamp(0, boardSize - 1);
    final int row =
        ((details.localPosition.dy - margin) / cell).round().clamp(0, boardSize - 1);
    _placeStone(row, col);
  }

  /// 在指定位置落子，並處理勝負、棋型提示與電腦回合。
  void _placeStone(int row, int col) {
    if (board[row][col] != emptyCell || winner != emptyCell) {
      return;
    }
    setState(() {
      board[row][col] = currentPlayer;
      history.add(MoveRecord(row, col, currentPlayer));
      // 落子回饋：系統點擊音效＋輕震動
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.lightImpact();

      final List<MoveRecord>? line = _checkWin(row, col, currentPlayer);
      if (line != null) {
        winner = currentPlayer;
        winLine = line;
        if (winner == blackStone) {
          blackWins++;
        } else {
          whiteWins++;
        }
        statusText = winner == blackStone ? '黑棋獲勝！' : '白棋獲勝！';
        HapticFeedback.mediumImpact();
        return;
      }

      // 棋型提示：活三、死四、活四
      final String playerName = currentPlayer == blackStone ? '黑棋' : '白棋';
      final PatternResult pattern = _analyzePattern(row, col, currentPlayer);
      String alert = '';
      if (pattern.openFourCount > 0) {
        alert = '$playerName 活四！';
      } else if (pattern.fourCount > 0 && pattern.openThreeCount > 0) {
        alert = '$playerName 死四活三！';
      } else if (pattern.fourCount > 0) {
        alert = '$playerName 死四！';
      } else if (pattern.openThreeCount >= 2) {
        alert = '$playerName 雙活三！';
      } else if (pattern.openThreeCount == 1) {
        alert = '$playerName 活三！';
      }

      // 換手
      currentPlayer =
          currentPlayer == blackStone ? whiteStone : blackStone;
      final String nextName = currentPlayer == blackStone ? '黑棋' : '白棋';
      statusText = alert.isEmpty ? '輪到$nextName' : '$alert 輪到$nextName';
    });

    // 人機模式：輪到電腦（白棋）就自動下
    if (vsComputer && winner == emptyCell && currentPlayer == whiteStone) {
      _computerMove();
    }
  }

  /// 電腦下棋：簡單評分法，優先自己連五／活四，其次擋對方活三／死四。
  Future<void> _computerMove() async {
    setState(() {
      computerThinking = true;
    });
    // 稍等一下，讓玩家看清自己的落子
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted || winner != emptyCell) {
      return;
    }
    final MoveRecord? best = _findBestMove(whiteStone);
    setState(() {
      computerThinking = false;
    });
    if (best != null) {
      _placeStone(best.row, best.col);
    }
  }

  /// 找出電腦最佳落子點：評估每個空格的進攻分＋防守分。
  MoveRecord? _findBestMove(int player) {
    final int opponent = player == blackStone ? whiteStone : blackStone;
    MoveRecord? best;
    double bestScore = -1;
    for (int row = 0; row < boardSize; row++) {
      for (int col = 0; col < boardSize; col++) {
        if (board[row][col] != emptyCell) {
          continue;
        }
        if (!_hasNeighbor(row, col)) {
          continue; // 只考慮已有棋子附近，減少無意義的遠點
        }
        final double attack = _scorePoint(row, col, player);
        final double defense = _scorePoint(row, col, opponent);
        // 防守權重略高，確保會擋活三／死四；進攻分高時仍優先自己贏
        final double total = attack + defense * 1.05;
        if (total > bestScore) {
          bestScore = total;
          best = MoveRecord(row, col, player);
        }
      }
    }
    // 棋盤全空時下天元（中心）
    return best ?? MoveRecord(boardSize ~/ 2, boardSize ~/ 2, player);
  }

  /// 檢查某格周圍兩格內是否有棋子。
  bool _hasNeighbor(int row, int col) {
    for (int dr = -2; dr <= 2; dr++) {
      for (int dc = -2; dc <= 2; dc++) {
        final int r = row + dr;
        final int c = col + dc;
        if (r < 0 || r >= boardSize || c < 0 || c >= boardSize) {
          continue;
        }
        if (board[r][c] != emptyCell) {
          return true;
        }
      }
    }
    return false;
  }

  /// 評估在 (row, col) 下 player 的棋子有多好：四個方向棋型分加總。
  double _scorePoint(int row, int col, int player) {
    const List<List<int>> directions = <List<int>>[
      <int>[0, 1], // 橫
      <int>[1, 0], // 直
      <int>[1, 1], // 斜下
      <int>[1, -1], // 斜上
    ];
    double score = 0;
    for (final List<int> dir in directions) {
      final int count = 1 +
          _countDirection(row, col, dir[0], dir[1], player) +
          _countDirection(row, col, -dir[0], -dir[1], player);
      final int openEnds = _openEnds(row, col, dir[0], dir[1], player);
      score += _lineScore(count, openEnds);
    }
    return score;
  }

  /// 棋型分數表：連子數與開放端數決定分數。
  double _lineScore(int count, int openEnds) {
    if (count >= 5) {
      return 100000; // 連五獲勝
    }
    if (count == 4 && openEnds == 2) {
      return 10000; // 活四
    }
    if (count == 4 && openEnds == 1) {
      return 1000; // 死四／沖四
    }
    if (count == 3 && openEnds == 2) {
      return 500; // 活三
    }
    if (count == 3 && openEnds == 1) {
      return 100; // 死三
    }
    if (count == 2 && openEnds == 2) {
      return 50; // 活二
    }
    if (count == 2 && openEnds == 1) {
      return 10;
    }
    return 1;
  }

  /// 從 (row, col) 沿某方向數連續同色棋子數（不含起點本身）。
  int _countDirection(int row, int col, int dr, int dc, int player) {
    int count = 0;
    int r = row + dr;
    int c = col + dc;
    while (r >= 0 &&
        r < boardSize &&
        c >= 0 &&
        c < boardSize &&
        board[r][c] == player) {
      count++;
      r += dr;
      c += dc;
    }
    return count;
  }

  /// 計算某方向連子的開放端數（0、1、2）：端點是空格才算開放。
  int _openEnds(int row, int col, int dr, int dc, int player) {
    int open = 0;
    // 正方向端點
    int r = row + dr;
    int c = col + dc;
    while (r >= 0 &&
        r < boardSize &&
        c >= 0 &&
        c < boardSize &&
        board[r][c] == player) {
      r += dr;
      c += dc;
    }
    if (r >= 0 && r < boardSize && c >= 0 && c < boardSize &&
        board[r][c] == emptyCell) {
      open++;
    }
    // 反方向端點
    r = row - dr;
    c = col - dc;
    while (r >= 0 &&
        r < boardSize &&
        c >= 0 &&
        c < boardSize &&
        board[r][c] == player) {
      r -= dr;
      c -= dc;
    }
    if (r >= 0 && r < boardSize && c >= 0 && c < boardSize &&
        board[r][c] == emptyCell) {
      open++;
    }
    return open;
  }

  /// 檢查剛下的棋是否連成五子，是則回傳五連座標。
  List<MoveRecord>? _checkWin(int row, int col, int player) {
    const List<List<int>> directions = <List<int>>[
      <int>[0, 1],
      <int>[1, 0],
      <int>[1, 1],
      <int>[1, -1],
    ];
    for (final List<int> dir in directions) {
      final List<MoveRecord> line = <MoveRecord>[MoveRecord(row, col, player)];
      // 正方向延伸
      int r = row + dir[0];
      int c = col + dir[1];
      while (r >= 0 &&
          r < boardSize &&
          c >= 0 &&
          c < boardSize &&
          board[r][c] == player) {
        line.add(MoveRecord(r, c, player));
        r += dir[0];
        c += dir[1];
      }
      // 反方向延伸
      r = row - dir[0];
      c = col - dir[1];
      while (r >= 0 &&
          r < boardSize &&
          c >= 0 &&
          c < boardSize &&
          board[r][c] == player) {
        line.add(MoveRecord(r, c, player));
        r -= dir[0];
        c -= dir[1];
      }
      if (line.length >= 5) {
        return line;
      }
    }
    return null;
  }

  /// 分析剛下的棋形成的棋型（活三、死四、活四數量）。
  PatternResult _analyzePattern(int row, int col, int player) {
    const List<List<int>> directions = <List<int>>[
      <int>[0, 1],
      <int>[1, 0],
      <int>[1, 1],
      <int>[1, -1],
    ];
    int openThree = 0;
    int four = 0;
    int openFour = 0;
    for (final List<int> dir in directions) {
      final int count = 1 +
          _countDirection(row, col, dir[0], dir[1], player) +
          _countDirection(row, col, -dir[0], -dir[1], player);
      final int openEnds = _openEnds(row, col, dir[0], dir[1], player);
      if (count == 3 && openEnds == 2) {
        openThree++;
      } else if (count == 4 && openEnds == 2) {
        openFour++;
      } else if (count == 4 && openEnds == 1) {
        four++;
      }
    }
    return PatternResult(
      openThreeCount: openThree,
      fourCount: four,
      openFourCount: openFour,
    );
  }

  /// 悔棋：雙人模式退一步；人機模式退兩步（玩家＋電腦）。
  void _undo() {
    if (history.isEmpty || computerThinking) {
      return;
    }
    setState(() {
      final int steps = vsComputer && history.length >= 2 ? 2 : 1;
      for (int i = 0; i < steps && history.isNotEmpty; i++) {
        final MoveRecord last = history.removeLast();
        board[last.row][last.col] = emptyCell;
        currentPlayer = last.player;
      }
      winner = emptyCell;
      winLine = <MoveRecord>[];
      statusText =
          currentPlayer == blackStone ? '已悔棋，輪到黑棋' : '已悔棋，輪到白棋';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('五子棋'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SizedBox(height: 8),
            // 模式選擇：人機對戰／雙人對戰
            SegmentedButton<bool>(
              segments: const <ButtonSegment<bool>>[
                ButtonSegment<bool>(value: true, label: Text('人機對戰')),
                ButtonSegment<bool>(value: false, label: Text('雙人對戰')),
              ],
              selected: <bool>{vsComputer},
              onSelectionChanged: (Set<bool> selection) {
                _setMode(selection.first);
              },
            ),
            const SizedBox(height: 8),
            // 狀態提示與勝場數
            Text(
              statusText,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            Text(
              '黑棋勝 $blackWins 場 · 白棋勝 $whiteWins 場',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            // 棋盤：正方形，點擊落子
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints constraints) {
                      final double size =
                          math.min(constraints.maxWidth, constraints.maxHeight);
                      return GestureDetector(
                        onTapDown: (TapDownDetails details) {
                          _onBoardTap(details, size);
                        },
                        child: CustomPaint(
                          size: Size(size, size),
                          painter: BoardPainter(
                            board: board,
                            lastMove:
                                history.isEmpty ? null : history.last,
                            winLine: winLine,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // 操作按鈕：悔棋、重新開始
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: _undo,
                  icon: const Icon(Icons.undo),
                  label: const Text('悔棋'),
                ),
                const SizedBox(width: 16),
                FilledButton.icon(
                  onPressed: _restart,
                  icon: const Icon(Icons.refresh),
                  label: const Text('重新開始'),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

/// 棋盤繪圖器：木色底、格線、星位、棋子、最後一手標記、獲勝紅線。
class BoardPainter extends CustomPainter {
  const BoardPainter({
    required this.board,
    required this.lastMove,
    required this.winLine,
  });

  /// 棋盤狀態。
  final List<List<int>> board;

  /// 最後一手（紅點標記用）。
  final MoveRecord? lastMove;

  /// 獲勝五連座標（紅線用）。
  final List<MoveRecord> winLine;

  @override
  void paint(Canvas canvas, Size size) {
    final double margin = size.width * 0.04;
    final double cell = (size.width - margin * 2) / (boardSize - 1);

    // 棋盤底色（木色）
    final Paint bgPaint = Paint()..color = const Color(0xFFDCB35C);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // 格線
    final Paint linePaint = Paint()
      ..color = const Color(0xFF5D4037)
      ..strokeWidth = 1;
    for (int i = 0; i < boardSize; i++) {
      final double pos = margin + cell * i;
      canvas.drawLine(
        Offset(margin, pos),
        Offset(size.width - margin, pos),
        linePaint,
      );
      canvas.drawLine(
        Offset(pos, margin),
        Offset(pos, size.height - margin),
        linePaint,
      );
    }

    // 星位（天元與四角星位）
    final Paint starPaint = Paint()..color = const Color(0xFF5D4037);
    const List<int> starPositions = <int>[3, 7, 11];
    for (final int r in starPositions) {
      for (final int c in starPositions) {
        canvas.drawCircle(
          Offset(margin + cell * c, margin + cell * r),
          cell * 0.08,
          starPaint,
        );
      }
    }

    // 棋子
    final double radius = cell * 0.46;
    for (int row = 0; row < boardSize; row++) {
      for (int col = 0; col < boardSize; col++) {
        final int stone = board[row][col];
        if (stone == emptyCell) {
          continue;
        }
        final Offset center =
            Offset(margin + cell * col, margin + cell * row);
        // 棋子陰影
        final Paint shadowPaint = Paint()
          ..color = Colors.black.withValues(alpha: 0.25);
        canvas.drawCircle(center + const Offset(1.5, 2), radius, shadowPaint);
        // 棋子本體
        final Paint stonePaint = Paint()
          ..color = stone == blackStone ? Colors.black : Colors.white;
        canvas.drawCircle(center, radius, stonePaint);
        if (stone == whiteStone) {
          // 白棋加灰色邊框，比較清楚
          final Paint borderPaint = Paint()
            ..color = Colors.grey
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1;
          canvas.drawCircle(center, radius, borderPaint);
        }
      }
    }

    // 最後一手紅點標記
    if (lastMove != null) {
      final Paint markPaint = Paint()..color = Colors.red;
      canvas.drawCircle(
        Offset(
          margin + cell * lastMove!.col,
          margin + cell * lastMove!.row,
        ),
        cell * 0.1,
        markPaint,
      );
    }

    // 獲勝紅線：連接五連兩端
    if (winLine.length >= 2) {
      final List<MoveRecord> sorted = List<MoveRecord>.of(winLine)
        ..sort((MoveRecord a, MoveRecord b) {
          final int byRow = a.row.compareTo(b.row);
          return byRow != 0 ? byRow : a.col.compareTo(b.col);
        });
      final Paint winPaint = Paint()
        ..color = Colors.red
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(margin + cell * sorted.first.col,
            margin + cell * sorted.first.row),
        Offset(margin + cell * sorted.last.col,
            margin + cell * sorted.last.row),
        winPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) {
    // 棋盤每次落子都變，直接重繪最簡單可靠
    return true;
  }
}
