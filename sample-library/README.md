# Sample wristReact library

Copy sounds.json to the root of your own public or private GitHub repository.

Use the web editor in /web-editor to add audio and icons. The editor creates the sounds/ and icons/ folders automatically and updates the manifest.

A sound entry looks like:

```json
{
  "id": "vine-boom",
  "name": "Vine Boom",
  "audio": "sounds/vine-boom.mp3",
  "icon": "icons/vine-boom.png"
}
```

Paths are relative to the repository root. Each page supports up to six sounds.
