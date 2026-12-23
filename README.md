<p align="center">
  <img src="docs/images/icon.png" width="128" alt="Hilal Notch icon">
</p>
<h1 align="center">Hilal Notch</h1>
<p align="center">Quran radio, prayer times and adhkar in your Mac’s notch.</p>
<p align="center"><b>English</b> · <a href="README.ar.md">العربية</a></p>

<p align="center"><img src="docs/images/notch-radio.jpg" width="900" alt="The open notch playing a reciter station, with the Arabic interface"></p>

Hilal Notch is a free, open-source app for macOS. It is based on [Boring Notch](https://github.com/TheBoredTeam/boring.notch) and adds features for Muslim users, with a full Arabic interface.

## What it adds

- **Quran radio:** live radio from Cairo and Saudi Arabia, and 28 continuous reciter stations.
- **Sleep timer:** stops the radio after 15, 30, 60 or 90 minutes.
- **Prayer times:** more than 31,000 cities in a searchable list, a choice of calculation method and Asr time, a countdown to the next prayer and optional alerts. Times are calculated on your Mac, so they work offline.
- **Adhkar:** morning, evening and after prayer, with a counter and the source of each dhikr.
- **Clipboard history:** the last 30 texts and images you copied, one click to copy again. Off until you turn it on, kept in memory only, and items that apps mark as private, such as passwords from most password managers, are skipped.
- **Tasbih:** a free counter with six phrases that remembers your count.
- **Seven languages:** Arabic, English, French, Spanish, German, Turkish and Simplified Chinese.

<p align="center">
  <img src="docs/images/notch-prayer.jpg" width="900" alt="Prayer times in the open notch, with a countdown to Maghrib"><br><br>
  <img src="docs/images/reciters-en.png" width="614" alt="Choosing a reciter"><br><br>
  <img src="docs/images/adhkar-en.png" width="614" alt="Morning adhkar with a counter"><br><br>
  <img src="docs/images/tasbih-en.png" width="614" alt="Tasbih counter">
</p>

It keeps the features of Boring Notch: music controls, calendar and reminders, a file shelf with AirDrop, a camera mirror, battery status, and volume and brightness indicators.

## Install

You need macOS 14 Sonoma or later, on a Mac with Apple silicon or Intel.

1. Download the app from [Releases](../../releases).
2. Move **Hilal Notch** to your Applications folder and open it.
3. The app is not notarized by Apple, so macOS blocks it the first time. If you trust this download, open **System Settings › Privacy & Security**, scroll down and click **Open Anyway**.

Nothing is updated automatically. Once a day the app asks GitHub for the latest version number and tells you if there is a newer one; you can turn this off in Settings → About.

## Build from source

1. Clone this repository.
2. Open `boringNotch.xcodeproj` in Xcode 26 or later.
3. Choose your team under **Signing & Capabilities**, then press **Run**.

## About the religious content

- **Prayer times** use the calculation method common in each country, which you can change in Settings → Prayer Times, and can differ from your local mosque by a few minutes. Follow your mosque or local authority when they differ.
- **Quran text** is the Tanzil “simple” text. **Adhkar** come from the hadith collections named under each one.
- Found a mistake in a text or a source? Please open an issue. These reports come first.

## Privacy

The app has no accounts, ads or analytics, and does not ask for your location: you choose your city from a list. It uses the internet to play the radio, to check GitHub for a new version once a day (optional), and for some music features such as cover art and optional lyrics.

## Credits

Hilal Notch is developed by **Abdulkhaliq Alhuthli**, with thanks to:

- [Boring Notch](https://github.com/TheBoredTeam/boring.notch) by TheBoredTeam and its contributors, the app this one is built on.
- [Adhan Swift](https://github.com/batoulapps/adhan-swift) by Batoul Apps, for prayer time calculation.
- [mp3quran.net](https://mp3quran.net), for the reciter stations.
- [GeoNames](https://www.geonames.org) for city locations, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), and [Wikidata](https://www.wikidata.org) for translated city names. The list was filtered and merged for this app.
- [Tanzil](https://tanzil.net), for the Quran text.
- Other components are listed in [THIRD_PARTY_LICENSES](THIRD_PARTY_LICENSES).

Hilal Notch is an independent project. It is not affiliated with or endorsed by TheBoredTeam, the radio stations or mp3quran.net.

## License

[GNU General Public License v3.0](LICENSE), the same as Boring Notch.
