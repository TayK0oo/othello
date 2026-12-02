# Author: Théo Cornu
import http.server
import json
import os
import sys
import threading

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from config import BLACK, WHITE
from engine import OthelloEngine
from players import load_player_config, make_ai, make_profile_player

ENGINE = OthelloEngine()
PLAYER_CONFIG = load_player_config()
GAME = {"state": ENGINE.initial_state()}
PLAYERS = {"black": None, "white": None}
LOCK = threading.Lock()
AI_BUSY = False


def current_player():
    return PLAYERS["black"] if GAME["state"].player == BLACK else PLAYERS["white"]


def ensure_players():
    if PLAYERS["black"] is None:
        PLAYERS["black"] = make_profile_player(ENGINE, PLAYER_CONFIG["default_black"], PLAYER_CONFIG)
    if PLAYERS["white"] is None:
        PLAYERS["white"] = make_profile_player(ENGINE, PLAYER_CONFIG["default_white"], PLAYER_CONFIG)


def state_payload():
    """Payload d'état ; l'appelant doit détenir LOCK."""
    state = GAME["state"]
    return {
        "board": ENGINE.board_list(state),
        "player": state.player,
        "legal": ENGINE.legal_moves(state),
        "score": list(ENGINE.score(state)),
        "move_number": state.move_number,
        "terminal": ENGINE.is_terminal(state),
    }


def acquire_ai():
    global AI_BUSY
    with LOCK:
        if AI_BUSY:
            return False
        AI_BUSY = True
        return True


def release_ai():
    global AI_BUSY
    with LOCK:
        AI_BUSY = False


def read_body(handler):
    length = int(handler.headers.get("Content-Length", 0) or 0)
    raw = handler.rfile.read(length) if length > 0 else b""
    if not raw:
        return {}
    try:
        body = json.loads(raw)
    except (ValueError, UnicodeDecodeError):
        return None
    return body if isinstance(body, dict) else None


class RequestHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=os.path.dirname(os.path.abspath(__file__)), **kwargs)

    def do_GET(self):
        if self.path == "/api/state":
            with LOCK:
                payload = state_payload()
            self.send_json(payload)
            return
        if self.path == "/api/profiles":
            self.send_json({"profiles": PLAYER_CONFIG["profiles"]})
            return
        super().do_GET()

    def do_POST(self):
        body = read_body(self)
        if body is None:
            self.send_json({"error": "corps JSON invalide"}, 400)
            return
        try:
            self.route_post(body)
        except Exception as error:
            self.send_json({"error": str(error)}, 500)

    def route_post(self, body):
        if self.path == "/api/config":
            black = make_profile_player(ENGINE, body.get("black", PLAYER_CONFIG["default_black"]), PLAYER_CONFIG)
            white = make_profile_player(ENGINE, body.get("white", PLAYER_CONFIG["default_white"]), PLAYER_CONFIG)
            black.new_game(BLACK)
            white.new_game(WHITE)
            with LOCK:
                PLAYERS["black"] = black
                PLAYERS["white"] = white
                GAME["state"] = ENGINE.initial_state()
                payload = state_payload()
            self.send_json(payload)
            return

        if self.path == "/api/new":
            with LOCK:
                ensure_players()
                PLAYERS["black"].new_game(BLACK)
                PLAYERS["white"].new_game(WHITE)
                GAME["state"] = ENGINE.initial_state()
                payload = state_payload()
            self.send_json(payload)
            return

        if self.path == "/api/move":
            move = body.get("move")
            if isinstance(move, bool) or not isinstance(move, int):
                self.send_json({"error": "coup invalide : entier attendu"}, 400)
                return
            with LOCK:
                try:
                    GAME["state"] = ENGINE.apply_move(GAME["state"], move)
                    payload = state_payload()
                except ValueError as error:
                    payload = {"error": str(error)}
            self.send_json(payload)
            return

        if self.path == "/api/ai":
            if not acquire_ai():
                self.send_json({"error": "IA déjà en cours", "busy": True}, 409)
                return
            try:
                self.handle_ai(body)
            finally:
                release_ai()
            return

        self.send_json({"error": "route inconnue"}, 404)

    def handle_ai(self, body):
        with LOCK:
            ensure_players()
            player = current_player()
            human = not hasattr(player, "time_budget_ms")
            if not human:
                budget = int(body.get("budget_ms", player.time_budget_ms))
                depth = int(body.get("depth", player.max_depth))
                if "strategy" in body:
                    color = "black" if GAME["state"].player == BLACK else "white"
                    PLAYERS[color] = make_ai(
                        ENGINE,
                        strategy=body["strategy"],
                        algo=player.algo,
                        depth=depth,
                        budget_ms=budget,
                        name=player.name,
                    )
                    player = PLAYERS[color]
                else:
                    player.time_budget_ms = budget
                    player.max_depth = depth
                snapshot = GAME["state"]
        if human:
            self.send_json({"error": "le joueur courant est humain"})
            return

        result = player.choose_move(snapshot)
        with LOCK:
            if GAME["state"].hash != snapshot.hash:
                payload = {"error": "état modifié pendant la recherche", "stale": True}
            else:
                GAME["state"] = ENGINE.apply_move(GAME["state"], result.move)
                payload = state_payload()
                payload.update({
                    "ai_move": result.move,
                    "ai_notation": ENGINE.to_notation(result.move),
                    "eval_score": result.eval_score,
                    "nodes": result.nodes,
                    "evals": result.evals,
                    "time_ms": round(result.time_ms, 2),
                    "depth_reached": result.depth_reached,
                    "timed_out": result.timed_out,
                })
        self.send_json(payload)

    def send_json(self, payload, status=200):
        data = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8000
    with http.server.ThreadingHTTPServer(("", port), RequestHandler) as server:
        print(f"http://localhost:{port}")
        server.serve_forever()
