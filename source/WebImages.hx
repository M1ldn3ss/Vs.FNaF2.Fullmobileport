package;

/**
 * Web build: images bigger than 4096 px are stored at half size (iPhone Safari memory).
 * The build writes their names to assets/data/web-half-size.txt; Flixel's FlxGraphic / FlxFrame
 * (patched copies in source/flixel) draw them back at their original size.
 */
class WebImages
{
	/** image path -> how many times smaller it is stored */
	static var halfSize:Map<String, Float>;

	/** 2 for an image stored at half size, otherwise 1. */
	public static function scaleFor(key:String):Float
	{
		#if (html5 || ASSET_FS)
		if (key == null)
			return 1;

		if (halfSize == null)
		{
			var list = "assets/data/web-half-size.txt";
			if (!openfl.utils.Assets.exists(list))
				return 1; // game data not ready yet (loading screen images are small anyway)
			halfSize = new Map();
			{
				for (line in openfl.utils.Assets.getText(list).split("\n"))
				{
					// "assets/shared/images/x.png 3" (older lists have no number: 2)
					line = StringTools.trim(line);
					if (line == "")
						continue;
					var space = line.lastIndexOf(" ");
					var factor = space == -1 ? Math.NaN : Std.parseFloat(line.substr(space + 1));
					if (Math.isNaN(factor))
						halfSize.set(line, 2);
					else
						halfSize.set(line.substr(0, space), factor);
				}
			}
			trace("WEB half-size images: " + Lambda.count(halfSize));
		}

		// "shared:assets/shared/images/x.png" -> "assets/shared/images/x.png"
		var path = key;
		var colon = path.indexOf(":");
		if (colon != -1)
			path = path.substr(colon + 1);
		// unique copies get a number after the name ("x.png2")
		var png = path.indexOf(".png");
		if (png != -1)
			path = path.substr(0, png + 4);
		if (halfSize.exists(path))
			return halfSize.get(path);
		// Psych 0.5.1 keeps mod pictures under their short name ("characters/foxy")
		if (png == -1 && halfSize.exists('mods/images/' + path + '.png'))
			return halfSize.get('mods/images/' + path + '.png');
		return 1;
		#else
		return 1;
		#end
	}
}
