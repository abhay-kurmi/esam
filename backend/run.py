import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "vendor"))
sys.path.insert(0, os.path.dirname(__file__))

try:
    import sqlite3  # noqa: F401
except ImportError:
    import pysqlite3
    sys.modules["sqlite3"] = pysqlite3

import uvicorn

if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8080"))
    uvicorn.run("app.main:app", host="0.0.0.0", port=port)
