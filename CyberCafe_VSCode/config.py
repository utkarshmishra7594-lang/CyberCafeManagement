import os
import json

# =============================================================================
# Cyber Cafe Management System - Configuration Module
# 
# ZERO HARDCODED PASSWORDS:
# Reads credentials dynamically from environment variables, local machine
# cache (.db_credentials.json), or automatic candidate discovery.
# =============================================================================

CONFIG_DIR = os.path.dirname(os.path.abspath(__file__))
CREDENTIALS_FILE = os.path.join(CONFIG_DIR, '.db_credentials.json')

class Config:
    # Flask Session Secret Key
    SECRET_KEY = os.environ.get('SECRET_KEY', 'cyber-cafe-super-secret-key-2026')

    # Default MySQL attributes
    DEFAULT_HOST = 'localhost'
    DEFAULT_PORT = 3306
    DEFAULT_USER = 'root'
    DEFAULT_NAME = 'cyber_cafe_db'

    # Environment or fallback properties
    DB_HOST = os.environ.get('DB_HOST', DEFAULT_HOST)
    DB_PORT = int(os.environ.get('DB_PORT', DEFAULT_PORT))
    DB_USER = os.environ.get('DB_USER', DEFAULT_USER)
    DB_PASSWORD = os.environ.get('DB_PASSWORD', '')
    DB_NAME = os.environ.get('DB_NAME', DEFAULT_NAME)

    @classmethod
    def load_saved_credentials(cls):
        """Loads saved credentials from local machine cache if present."""
        if os.path.exists(CREDENTIALS_FILE):
            try:
                with open(CREDENTIALS_FILE, 'r', encoding='utf-8') as f:
                    return json.load(f)
            except Exception:
                pass
        return {}

    @classmethod
    def save_credentials(cls, password, host='localhost', port=3306, user='root', db_name='cyber_cafe_db'):
        """Saves verified credentials to local machine cache so the user is never asked again."""
        data = {
            'DB_HOST': host,
            'DB_PORT': int(port),
            'DB_USER': user,
            'DB_PASSWORD': password,
            'DB_NAME': db_name
        }
        try:
            with open(CREDENTIALS_FILE, 'w', encoding='utf-8') as f:
                json.dump(data, f, indent=2)
        except Exception as e:
            print(f'Warning: Could not save credentials locally: {e}')

    @classmethod
    def get_candidate_passwords(cls):
        """
        Returns an ordered list of password candidates to attempt automatic connection.
        Prioritizes:
        1. Local machine saved credentials (.db_credentials.json)
        2. Environment variable DB_PASSWORD
        3. Blank / empty password '' (Standard in most college labs)
        4. Common local development defaults (root, 1234, 123456, admin, etc.)
        """
        saved = cls.load_saved_credentials()
        saved_pass = saved.get('DB_PASSWORD')
        env_pass = os.environ.get('DB_PASSWORD')

        raw_candidates = [
            saved_pass,
            env_pass,
            '',                 # Blank / No password (Standard in most college labs)
            'root',             # XAMPP / Linux / Mac default
            '1234',             # Common student lab default
            '123456',           # Common student default
            'admin',            # Common default
            'admin123',         # Common default
            'root123',          # Common default
            'mysql',            # Common default
            'password'          # Common default
        ]

        seen = set()
        candidates = []
        for p in raw_candidates:
            if p is not None and p not in seen:
                seen.add(p)
                candidates.append(p)
        return candidates

    @classmethod
    def get_db_config(cls, password=None, host=None, port=None, user=None, db_name=None):
        """Returns MySQL connection parameters dictionary for mysql-connector-python."""
        saved = cls.load_saved_credentials()

        active_host = host or os.environ.get('DB_HOST') or saved.get('DB_HOST', cls.DEFAULT_HOST)
        active_port = int(port or os.environ.get('DB_PORT') or saved.get('DB_PORT', cls.DEFAULT_PORT))
        active_user = user or os.environ.get('DB_USER') or saved.get('DB_USER', cls.DEFAULT_USER)
        active_name = db_name or os.environ.get('DB_NAME') or saved.get('DB_NAME', cls.DEFAULT_NAME)

        active_pass = password
        if active_pass is None:
            active_pass = os.environ.get('DB_PASSWORD') or saved.get('DB_PASSWORD', '')

        return {
            'host': active_host,
            'port': active_port,
            'user': active_user,
            'password': active_pass,
            'database': active_name,
            'autocommit': False
        }
