"""Update named Servarr fields while preserving provider defaults/settings."""


def servarr_fields(fields, settings):
    result = [dict(field) for field in fields]
    by_name = {field["name"]: field for field in result}
    for name, value in settings.items():
        if name in by_name:
            by_name[name]["value"] = value
        else:
            result.append({"name": name, "value": value})
    return result


class FilterModule:
    def filters(self):
        return {"servarr_fields": servarr_fields, "servarr_error": servarr_error}


def servarr_error(result, private_values):
    """Show only validation messages, redacting supplied values; never dump responses."""
    errors = result.get("json")
    messages = []
    if isinstance(errors, dict):
        # ASP.NET binding errors use ProblemDetails rather than a validation list.
        binding_errors = errors.get("errors", {})
        if isinstance(binding_errors, dict):
            for values in binding_errors.values():
                messages.extend(value for value in (values if isinstance(values, list) else [values])
                                if isinstance(value, str))
        if not messages:
            messages.extend(errors[key] for key in ("title", "detail", "message")
                            if isinstance(errors.get(key), str))
    if isinstance(errors, list):
        for error in errors:
            if isinstance(error, dict) and isinstance(error.get("errorMessage"), str):
                message = error["errorMessage"]
                messages.append(message)
    for value in private_values:
        if isinstance(value, str) and value:
            messages = [message.replace(value, "[redacted]") for message in messages]
    status = result.get("status", "unknown")
    return f"HTTP {status}: " + ("; ".join(messages) if messages else
                                "No validation message available. Check the application's logs.")
