# Author: Théo Cornu
import sys

from config import OUTPUT_DIR
from engine import OthelloEngine
from harness import play_game
from players import load_player_config, make_profile_player


def print_help(config):
    print("Usage : python cli.py <profil_noir> <profil_blanc> [nb_parties] [--seed N]")
    print("        python cli.py replay <fichier.txt>")
    print("Profils disponibles :", ", ".join(config["profiles"].keys()))
    print("Exemples :")
    print("  python cli.py human mixed_ai")
    print("  python cli.py positional_ai mobility_ai 5")
    print("  python cli.py positional_ai absolute_ai 3 --seed 42")
    print("  python cli.py replay runs/games/positional_ai_vs_absolute_ai_0.txt")


def _parse_arguments(arguments):
    seed = 0
    positional = []
    index = 0
    while index < len(arguments):
        if arguments[index] == "--seed":
            if index + 1 >= len(arguments):
                raise ValueError("--seed attend une valeur")
            seed = int(arguments[index + 1])
            index += 2
        else:
            positional.append(arguments[index])
            index += 1
    return positional, seed


def replay(engine, path):
    try:
        with open(path, "r", encoding="utf-8") as file:
            lines = file.readlines()
    except OSError as error:
        print(f"Erreur : fichier illisible {path} : {error}", file=sys.stderr)
        return

    state = engine.initial_state()
    print(f"{'ply':>3}  {'joueur':<5} {'coup':<5} {'eval':>8}  score")
    for raw_line in lines:
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split(";")
        if len(parts) != 4:
            print(f"Erreur : ligne illisible : {line}", file=sys.stderr)
            return
        ply, side, notation, eval_score = parts
        try:
            move = engine.from_notation(notation)
        except ValueError:
            print(f"Erreur : notation invalide au ply {ply} : {notation}", file=sys.stderr)
            return
        if move not in engine.legal_moves(state):
            print(f"Erreur : coup illégal au ply {ply} : {notation}", file=sys.stderr)
            return
        state = engine.apply_move(state, move)
        black_score, white_score = engine.score(state)
        print(f"{ply:>3}  {side:<5} {notation:<5} {eval_score:>8}  {black_score}-{white_score}")

    black_score, white_score = engine.score(state)
    if black_score > white_score:
        winner = "noir"
    elif white_score > black_score:
        winner = "blanc"
    else:
        winner = "nul"
    print(f"Gagnant : {winner} ({black_score}-{white_score})")


def main():
    config = load_player_config()
    arguments = sys.argv[1:]
    if not arguments or arguments[0] in ("-h", "--help", "help"):
        print_help(config)
        return

    try:
        positional, seed = _parse_arguments(arguments)
    except ValueError as error:
        print(f"Erreur : {error}", file=sys.stderr)
        return

    if not positional:
        print_help(config)
        return

    if positional[0] == "replay":
        if len(positional) < 2:
            print("Erreur : fichier de partie manquant", file=sys.stderr)
            return
        replay(OthelloEngine(), positional[1])
        return

    if len(positional) < 2:
        print_help(config)
        return

    black_profile = positional[0]
    white_profile = positional[1]
    games = int(positional[2]) if len(positional) > 2 else 1

    engine = OthelloEngine()
    black = make_profile_player(engine, black_profile, config)
    white = make_profile_player(engine, white_profile, config)

    for game_index in range(games):
        result = play_game(
            engine, black, white,
            game_id=f"{black_profile}_vs_{white_profile}_{game_index}",
            out_dir=OUTPUT_DIR,
            seed=seed,
        )
        print(
            f"Partie {game_index + 1} : gagnant={result.winner} "
            f"score={result.score} coups={len(result.moves)}"
        )


if __name__ == "__main__":
    main()
