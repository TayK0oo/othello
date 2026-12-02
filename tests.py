# Author: Théo Cornu
import random

from config import BLACK, WHITE, PASS, CELL_COUNT, EVALUATION_BOUND
from engine import OthelloEngine, State
from evals import make_evaluator, EVALUATION_NAMES


def test_perft():
    engine = OthelloEngine()
    state = engine.initial_state()
    expected = {1: 4, 2: 12, 3: 56, 4: 244, 5: 1396, 6: 8200}
    for depth, count in expected.items():
        result = engine.perft(state, depth)
        print(depth, result, count)
        assert result == count
    print("perft OK")


def test_symmetry_and_bounds():
    engine = OthelloEngine()
    state = engine.initial_state()
    for name in EVALUATION_NAMES:
        evaluator = make_evaluator(name, engine)
        for player in (1, 2):
            value = evaluator(state, player)
            assert abs(value) < EVALUATION_BOUND
        assert abs(evaluator(state, 1) + evaluator(state, 2)) < 1e-9
    print("symétrie + bornes OK")


def test_hash_consistency():
    engine = OthelloEngine()
    state = engine.initial_state()
    move = engine.legal_moves(state)[0]
    next_state = engine.apply_move(state, move)
    assert next_state.hash == engine._hash(next_state.black, next_state.white, next_state.player)
    print("hash OK")


def test_pass_rule():
    engine = OthelloEngine()
    # Position trouvée par exploration aléatoire : seule la case a1 est vide,
    # noir au trait sans coup disponible alors que blanc en a un.
    black = 9476032790278802182
    white = 8970711283430749432
    state = State(black, white, BLACK, 59, engine._hash(black, white, BLACK))
    assert engine.legal_moves(state) == [PASS]
    next_state = engine.apply_move(state, PASS)
    assert next_state.player == WHITE
    assert next_state.move_number == state.move_number
    assert next_state.black == state.black
    assert next_state.white == state.white
    assert next_state.hash == engine._hash(next_state.black, next_state.white, WHITE)
    print("passe OK")


def test_terminal():
    engine = OthelloEngine()
    black = (1 << CELL_COUNT) - 1
    state = State(black, 0, BLACK, 60, engine._hash(black, 0, BLACK))
    assert engine.legal_moves(state) == []
    assert engine.is_terminal(state)
    assert engine.perft(state, 1) == 1
    print("terminal OK")


def test_multi_direction_flips():
    engine = OthelloEngine()
    # Position issue d'une partie aléatoire après deux coups : blanc joue c3 (18)
    # et retourne des pions vers le sud et le sud-est.
    black = sum(1 << index for index in (26, 27, 28))
    white = sum(1 << index for index in (34, 35, 36))
    state = State(black, white, WHITE, 2, engine._hash(black, white, WHITE))
    next_state = engine.apply_move(state, 18)
    assert next_state.black == 1 << 28
    assert next_state.white == sum(1 << index for index in (18, 26, 27, 34, 35, 36))
    assert next_state.player == BLACK
    assert next_state.move_number == 3
    assert next_state.hash == engine._hash(next_state.black, next_state.white, BLACK)
    print("retournements multi-directions OK")


def test_illegal_moves():
    engine = OthelloEngine()
    state = engine.initial_state()
    for move in (27, 64, -2):
        try:
            engine.apply_move(state, move)
        except ValueError:
            continue
        raise AssertionError(f"coup {move} aurait dû être refusé")
    try:
        engine.apply_move(state, PASS)
    except ValueError:
        pass
    else:
        raise AssertionError("passe aurait dû être refusée")
    print("coups illégaux OK")


def test_notation():
    engine = OthelloEngine()
    for move in range(CELL_COUNT):
        assert engine.from_notation(engine.to_notation(move)) == move
    assert engine.from_notation("PASS") == PASS
    for text in ("z9", "a", "a0", ""):
        try:
            engine.from_notation(text)
        except ValueError:
            continue
        raise AssertionError(f"notation {text!r} aurait dû être refusée")
    print("notation OK")


def test_hash_incremental():
    engine = OthelloEngine()
    generator = random.Random(42)
    for _ in range(50):
        state = engine.initial_state()
        while not engine.is_terminal(state):
            moves = engine.legal_moves(state)
            if not moves:
                break
            state = engine.apply_move(state, generator.choice(moves))
            assert state.hash == engine._hash(state.black, state.white, state.player)
    print("hash incrémental OK")


if __name__ == "__main__":
    test_perft()
    test_symmetry_and_bounds()
    test_hash_consistency()
    test_pass_rule()
    test_terminal()
    test_multi_direction_flips()
    test_illegal_moves()
    test_notation()
    test_hash_incremental()
    print("TOUT EST OK")
