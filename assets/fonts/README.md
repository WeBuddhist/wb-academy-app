# Fonts

The website's fonts, from [Google Fonts](https://github.com/google/fonts/tree/main/ofl). Flutter can't read the website's own files, which are in another format. Their licences are in `assets/licences/`.

`NotoSerifTibetan.ttf` only has the Tibetan letters. The full font also has English ones, and the app would then use it for Vietnamese. To make it again, download the full font as `full.ttf` and run:

```bash
python3 -m fontTools.subset full.ttf --unicodes=U+0F00-0FFF,U+25CC --layout-features='*' --name-IDs='*' --notdef-outline --output-file=NotoSerifTibetan.ttf
```
