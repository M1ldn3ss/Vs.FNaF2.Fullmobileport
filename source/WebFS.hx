package;

#if (sys && !ASSET_FS)
typedef FileSystem = sys.FileSystem;
typedef File = sys.io.File;

/** PC: pictures and sounds straight from files. */
class WebFiles
{
	public static function loadBitmap(path:String):openfl.display.BitmapData
		return openfl.display.BitmapData.fromFile(path);

	public static function loadSound(path:String):openfl.media.Sound
		return openfl.media.Sound.fromFile(path);
}
#else
import openfl.display.BitmapData;
import openfl.utils.Assets;

using StringTools;

/**
 * Stand-in for sys.FileSystem / sys.io.File on Android and in browsers (define ASSET_FS):
 * the mod's files are read from the game's assets (inside the APK / next to the web page),
 * so Psych's mods code works without copying anything to the phone.
 * Which files exist comes from assets/data/web-files.txt (made by the web build workflow);
 * the contents come from the game's asset libraries (default, "mods", "shared").
 * Writing is ignored (saves go through FlxG.save instead).
 */
class WebFiles
{
	static var files:Map<String, Bool> = null;
	static var dirs:Map<String, Array<String>> = null;
	static final LIBRARIES:Array<String> = ['', 'modmenu:', 'modimg:', 'mods:', 'shared:', 'songs:', 'videos:'];

	public static function norm(path:String):String
	{
		if (path == null)
			return '';
		path = path.replace('\\', '/');
		while (path.startsWith('./'))
			path = path.substr(2);
		while (path.indexOf('//') != -1)
			path = path.replace('//', '/');
		var colon = path.indexOf(':');
		if (colon != -1 && colon < 12)
			path = path.substr(colon + 1); // "shared:assets/..." -> "assets/..."
		if (path.endsWith('/'))
			path = path.substr(0, path.length - 1);
		return path;
	}

	static function index()
	{
		if (files != null)
			return;
		files = new Map();
		dirs = new Map();
		dirs.set('', []);
		var list = Assets.exists('assets/data/web-files.txt') ? Assets.getText('assets/data/web-files.txt') : '';
		for (line in list.split('\n'))
		{
			var f = line.trim();
			if (f.length == 0)
				continue;
			files.set(f, true);
			// register every parent folder
			var child = f;
			var slash = child.lastIndexOf('/');
			while (true)
			{
				var parent = slash == -1 ? '' : child.substr(0, slash);
				var name = slash == -1 ? child : child.substr(slash + 1);
				var known = dirs.exists(parent);
				if (!known)
					dirs.set(parent, []);
				var kids = dirs.get(parent);
				if (kids.indexOf(name) == -1)
					kids.push(name);
				if (known || parent == '')
					break;
				child = parent;
				slash = child.lastIndexOf('/');
			}
		}
	}

	public static function isFile(path:String):Bool
	{
		index();
		return files.exists(norm(path));
	}

	public static function isDir(path:String):Bool
	{
		index();
		return dirs.exists(norm(path));
	}

	public static function children(path:String):Array<String>
	{
		index();
		var kids = dirs.get(norm(path));
		return kids == null ? [] : kids.copy();
	}

	/** The asset id (with library prefix) that holds this file, or null. */
	public static function assetId(path:String, ?type:openfl.utils.AssetType):String
	{
		var p = norm(path);
		for (lib in LIBRARIES)
			if (Assets.exists(lib + p, type))
				return lib + p;
		return null;
	}

	public static function text(path:String):String
	{
		var id = assetId(path, TEXT);
		if (id == null)
			id = assetId(path);
		if (id == null)
			return null;
		try
		{
			return Assets.getText(id);
		}
		catch (e:Dynamic)
		{
			return null;
		}
	}

	public static function bitmap(path:String):BitmapData
	{
		var id = assetId(path, IMAGE);
		#if html5
		// browsers: pictures are downloaded before the song (WebMods) and kept in the cache
		return id == null ? null : Assets.getBitmapData(id, true);
		#else
		return id == null ? null : Assets.getBitmapData(id, false);
		#end
	}

	public static function loadBitmap(path:String):BitmapData
		return bitmap(path);

	/** Browsers stream sounds from the server; Android reads them from the APK. */
	public static function loadSound(path:String):openfl.media.Sound
	{
		#if html5
		return openfl.media.Sound.fromFile(norm(path));
		#else
		var id = assetId(path, SOUND);
		if (id == null)
			id = assetId(path, MUSIC);
		return id == null ? null : Assets.getSound(id, false);
		#end
	}
}

class FileSystem
{
	public static function exists(path:String):Bool
		return WebFiles.isFile(path) || WebFiles.isDir(path);

	public static function isDirectory(path:String):Bool
		return WebFiles.isDir(path);

	public static function readDirectory(path:String):Array<String>
		return WebFiles.children(path);

	public static function createDirectory(path:String):Void {}

	public static function deleteFile(path:String):Void {}
}

class File
{
	public static function getContent(path:String):String
		return WebFiles.text(path);

	public static function getBytes(path:String):haxe.io.Bytes
	{
		var id = WebFiles.assetId(path);
		return id == null ? null : Assets.getBytes(id);
	}

	public static function saveContent(path:String, content:String):Void {}

	public static function saveBytes(path:String, bytes:haxe.io.Bytes):Void {}
}
#end
