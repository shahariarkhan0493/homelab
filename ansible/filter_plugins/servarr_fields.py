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
        return {"servarr_fields": servarr_fields}
