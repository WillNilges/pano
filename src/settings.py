import os
from pathlib import Path

from dotenv import load_dotenv

load_dotenv()

# In prod the secrets come from OpenBao: the agent injector writes each key from
# kv/<cluster>/pano into a file here before the container starts. There is no
# such directory locally, so everything falls back to the environment (or .env).
SECRET_DIR = Path(os.getenv("PANO_SECRET_DIR", "/vault/secrets"))


def secret(name: str, default: str | None = None) -> str | None:
    """Read a secret, preferring the injected file over the environment.

    Raises RuntimeError when the secret is absent and no default is given, so a
    missing OpenBao secret fails loudly at startup instead of silently returning
    None. Rotating a secret in OpenBao requires a pod restart - the agent
    re-renders the files, but this module reads them at import time.
    """
    path = SECRET_DIR / name
    if path.is_file():
        return path.read_text().strip()

    value = os.getenv(name)
    if value is None:
        if default is None:
            raise RuntimeError(
                f"missing secret {name!r}: no file at {path} and no env var"
            )
        return default
    return value


WORKING_DIRECTORY = "/tmp/pano"
UPLOAD_DIRECTORY = f"{WORKING_DIRECTORY}/upload"

PG_CONN = secret("PG_CONN")

GARAGE_SECURE = secret("GARAGE_SECURE", "true") != "False"
GARAGE_URL = secret("GARAGE_URL")
GARAGE_BUCKET = secret("GARAGE_BUCKET")
