# Author: Théo Cornu
import csv
import os
import sys
from dataclasses import dataclass

from config import BLACK, WHITE, PASS, CONTRACT_VERSION, TIME_TOLERANCE, OUTPUT_DIR

MOVES_HEADER = [
    "contract_version", "game_id", "ply", "player", "player_name", "move",
    "eval_score", "nodes", "evals", "time_ms", "depth_reached", "timed_out",
    "tt_hits",
]
MATCHES_HEADER = [
    "contract_version", "game_id", "seed", "black_name", "white_name",
    "black_algo", "white_algo", "black_eval", "white_eval", "max_depth",
    "time_budget_ms", "black_score", "white_score", "winner", "n_plies",
    "timeout_violations",
]


@dataclass
class GameResult:
    winner: int
    score: tuple
    moves: list
    move_results: list


def _player_name(player):
    return getattr(player, "name", player.__class__.__name__)


def _player_algo(player):
    return getattr(player, "algo", "human")


def _player_depth(player):
    return getattr(player, "max_depth", "")


def _player_budget(player):
    return getattr(player, "time_budget_ms", "")


def _player_eval(player):
    return getattr(player, "strategy", "-")


def _open_csv(path, header):
    has_content = os.path.exists(path) and os.path.getsize(path) > 0
    file = open(path, "a", newline="", encoding="utf-8")
    if not has_content:
        csv.writer(file).writerow(header)
    return file


def _write_outputs(engine, game_id, black, white, result, out_dir, seed,
                   move_log, timeout_violations):
    games_dir = os.path.join(out_dir, "games")
    os.makedirs(games_dir, exist_ok=True)

    with _open_csv(os.path.join(out_dir, "moves.csv"), MOVES_HEADER) as file:
        writer = csv.writer(file)
        for ply, player_color, player_name, move_result in move_log:
            if move_result is None:
                continue
            writer.writerow([
                CONTRACT_VERSION, game_id, ply, player_color, player_name,
                move_result.move, round(move_result.eval_score, 3),
                move_result.nodes, move_result.evals,
                round(move_result.time_ms, 3), move_result.depth_reached,
                move_result.timed_out, move_result.tt_hits,
            ])

    with open(os.path.join(games_dir, f"{game_id}.txt"), "w", encoding="utf-8") as file:
        file.write(f"# game_id={game_id} seed={seed} contract={CONTRACT_VERSION}\n")
        for ply, player_color, _name, move_result in move_log:
            side = "black" if player_color == BLACK else "white"
            notation = engine.to_notation(result.moves[ply])
            score = "-" if move_result is None else round(move_result.eval_score, 3)
            file.write(f"{ply};{side};{notation};{score}\n")

    with _open_csv(os.path.join(out_dir, "matches.csv"), MATCHES_HEADER) as file:
        writer = csv.writer(file)
        writer.writerow([
            CONTRACT_VERSION, game_id, seed,
            _player_name(black), _player_name(white),
            _player_algo(black), _player_algo(white),
            _player_eval(black), _player_eval(white),
            _player_depth(black), _player_budget(black),
            result.score[0], result.score[1], result.winner,
            len(result.moves), timeout_violations,
        ])


def play_game(engine, black, white, *, game_id="game", out_dir=OUTPUT_DIR, seed=0):
    black.new_game(BLACK)
    white.new_game(WHITE)
    state = engine.initial_state()
    moves = []
    move_results = []
    move_log = []
    timeout_violations = 0

    while not engine.is_terminal(state):
        legal = engine.legal_moves(state)
        if not legal:
            break
        player_color = state.player
        player = black if player_color == BLACK else white
        player_name = _player_name(player)
        ply = len(moves)
        if legal == [PASS]:
            moves.append(PASS)
            move_log.append((ply, player_color, player_name, None))
            state = engine.apply_move(state, PASS)
            continue

        move_result = player.choose_move(state)
        move = move_result.move
        if move not in legal:
            winner = 3 - player_color
            print(
                f"coup illégal : partie {game_id}, ply {ply}, "
                f"{player_name} joue {move!r} ; forfait.",
                file=sys.stderr,
            )
            result = GameResult(winner, engine.score(state), moves, move_results)
            _write_outputs(engine, game_id, black, white, result, out_dir, seed,
                           move_log, timeout_violations)
            return result

        budget = getattr(player, "time_budget_ms", 1000) or 1000
        if move_result.time_ms > TIME_TOLERANCE * budget:
            timeout_violations += 1

        state = engine.apply_move(state, move)
        moves.append(move)
        move_results.append(move_result)
        move_log.append((ply, player_color, player_name, move_result))

    final_score = engine.score(state)
    winner = BLACK if final_score[0] > final_score[1] else (
        WHITE if final_score[1] > final_score[0] else 0
    )
    result = GameResult(winner, final_score, moves, move_results)
    _write_outputs(engine, game_id, black, white, result, out_dir, seed,
                   move_log, timeout_violations)
    return result
