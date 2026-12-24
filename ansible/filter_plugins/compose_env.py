"""Quote literal values for service-specific Docker Compose .env files."""

import json


def compose_env(value):
    # Compose decodes quoted escapes and treats \$ as a literal dollar sign.
    # JSON quoting handles quotes, backslashes and line breaks; disable
    # interpolation without changing passwords containing $NAME or ${NAME}.
    text = str(value)
    if "\x00" in text:
        raise ValueError("Environment values cannot contain NUL characters")
    return json.dumps(text, ensure_ascii=False).replace("$", "\\$")


class FilterModule:
    def filters(self):
        return {"compose_env": compose_env}
