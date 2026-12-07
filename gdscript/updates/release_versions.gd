class_name ReleaseVersions
extends RefCounted
## Published stable versions of the demo and addons. Store downloads take priority; release dates come from GitHub.


## A stable major.minor.patch version, without the tag prefix or build metadata; empty for unsupported versions.
static func normalize(value: String) -> String:
	var pattern := RegEx.create_from_string("^(?:v\\.?)?([0-9]{1,9})\\.([0-9]{1,9})\\.([0-9]{1,9})(?:\\+[0-9A-Za-z.-]+)?$")
	var found := pattern.search(value)
	if found == null:
		return ""
	return "%d.%d.%d" % [int(found.get_string(1)), int(found.get_string(2)), int(found.get_string(3))]


## Numeric comparison: for example, 1.10.0 is newer than 1.9.0. Both arguments must be normalized versions.
static func compare(left: String, right: String) -> int:
	var a := left.split(".")
	var b := right.split(".")
	for index in 3:
		if int(a[index]) != int(b[index]):
			return 1 if int(a[index]) > int(b[index]) else -1
	return 0


## Keep only published stable releases with supported tags. Ignore remote links; callers construct trusted URLs.
static func from_github(value: Array) -> Array[Dictionary]:
	var releases: Array[Dictionary] = []
	for item: Variant in value:
		if not item is Dictionary:
			continue
		var draft: Variant = item.get("draft")
		var prerelease: Variant = item.get("prerelease")
		if not draft is bool or not prerelease is bool or draft or prerelease:
			continue
		var tag: Variant = item.get("tag_name", "")
		if not tag is String:
			continue
		var version := normalize(tag)
		if version.is_empty():
			continue
		var published: Variant = item.get("published_at", "")
		var date := ""
		if published is String:
			var stamp := RegEx.create_from_string("^[0-9]{4}-(?:0[1-9]|1[0-2])-(?:0[1-9]|[12][0-9]|3[01])T")
			if stamp.search(published) != null:
				date = published.left(10)
		releases.append({"version": version, "tag": tag, "date": date})
	return releases


## Read the Store's published download selector, not the changelog or links to external releases.
## An unrecognized page is an error, rather than evidence that there is no update.
static func from_store(html: String) -> Dictionary:
	var selector := RegEx.create_from_string(
			"(?is)<select\\b[^>]*\\s+id\\s*=\\s*[\"']version-dropdown[\"'][^>]*>(.*?)</select\\s*>")
	var found := selector.search(html)
	var versions := PackedStringArray()
	if found == null:
		return {"ok": false, "versions": versions}
	var options := RegEx.create_from_string("(?is)<option\\b([^>]*)>")
	var version_attr := RegEx.create_from_string("(?i)(?:^|\\s)data-version\\s*=\\s*[\"']([^\"']+)[\"']")
	var stable_attr := RegEx.create_from_string("(?i)(?:^|\\s)data-stable\\s*=\\s*[\"']true[\"']")
	for option: RegExMatch in options.search_all(found.get_string(1)):
		var attributes := option.get_string(1)
		var tag := version_attr.search(attributes)
		if tag != null and stable_attr.search(attributes) != null:
			var version := normalize(tag.get_string(1))
			if not version.is_empty() and version not in versions:
				versions.append(version)
	return {"ok": not versions.is_empty(), "versions": versions}


## Select a download newer than the installed version. Any newer Store download wins over GitHub.
## A Store version uses only its matching GitHub release's date, even when GitHub has a later release.
static func select(installed: String, github: Array[Dictionary], store: PackedStringArray) -> Dictionary:
	var current := normalize(installed)
	if current.is_empty():
		return {}
	var store_version := current
	for version in store:
		if compare(version, store_version) > 0:
			store_version = version
	if store_version != current:
		var release := find_github(github, store_version)
		return {"source": "store", "version": store_version, "tag": release.get("tag", "v" + store_version),
				"date": release.get("date", "")}
	var latest: Dictionary = {}
	for release in github:
		if compare(release.version, current) > 0 and (
				latest.is_empty() or compare(release.version, latest.version) > 0):
			latest = release
	if latest.is_empty():
		return {}
	var result := latest.duplicate()
	result["source"] = "github"
	return result


static func find_github(releases: Array[Dictionary], version: String) -> Dictionary:
	for release in releases:
		if release.version == version:
			return release
	return {}
