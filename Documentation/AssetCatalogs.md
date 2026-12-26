# Using unpacked asset catalogs

Add the catalog directory to the target's resources in GNUmakefile.
GNUstep Make copies its contents into the bundle alongside ordinary files.

```make
MyApp_RESOURCE_FILES = Assets.xcassets Logo.png
```

Keep each asset's Contents.json and payload files together. Multiple
catalogs can live at the resource root. Give each asset of the same type
a unique name across those catalogs. A folder with the
`provides-namespace` property contributes a component to the lookup name,
such as `Toolbar/Save`. Other grouping folders are transparent.

```objc
NSImage *logo = [NSImage imageNamed: @"Logo"];
NSImage *save = [NSImage imageNamed: @"Toolbar/Save"];
NSColor *ink = [NSColor colorNamed: @"Ink"];
NSDataAsset *sample = [[NSDataAsset alloc] initWithName: @"Sample"];
```

For framework or plug-in resources, use `[bundle imageForResource:]`,
`[NSColor colorNamed:bundle:]`, or `[[NSDataAsset alloc] initWithName:bundle:]`.
GNUstep indexes catalogs per bundle on first use. Restart the application
after changing the catalog.

## Lookup rules

* Images retain the named image cache and bundle-specific theme overrides.
  Ordinary image files take precedence over an equally named imageset.
  General theme and system images are fallbacks. Each available 1x, 2x
  and 3x bitmap becomes a representation sized in points. Use
  `imageForResource:` for all scales. `pathForImageResource:` returns a
  single path at the lowest available scale.
* Named colors support sRGB and gamma 2.2 grayscale components.
  Existing NSColorList lookups use their original API.
* NSDataAsset checks standalone datasets and ordinary resources before
  looking for a dataset in a catalog.

The reader prefers mac entries over universal entries and uses default
variants. Appearance-specific entries, app icon generation and compiled
Assets.car files are outside its scope.
