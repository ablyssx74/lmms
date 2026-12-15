# LMMS on Vitruvian

Built on Vitruvian (Debian 13) with Qt 5 and the usual LMMS dependencies (cmake, ninja-build, qtbase5-dev, qttools5-dev,
libqt5x11extras5-dev, libqt5svg5-dev, libsndfile1-dev, libfluidsynth-dev, libfltk1.3-dev, libogg-dev, libvorbis-dev,
libmp3lame-dev, portaudio19-dev, libgig-dev, lv2-dev, liblilv-dev, libsuil-dev, liblist-moreutils-perl):

    cmake -G Ninja -B build -S . -DCMAKE_BUILD_TYPE=Release -DWANT_QT5=ON -DWANT_VST=OFF -DWANT_WEAKJACK=OFF \
        -DWANT_CARLA=OFF -DWANT_STK=OFF -DCMAKE_INSTALL_PREFIX=/system/apps/LMMS
    ninja -C build
    g++ -o vitruvian/seticon vitruvian/seticon.cpp $(pkg-config --cflags --libs vos) -lbe -lroot
    ./package-vitruvian.sh      # lmms-vitruvian_<version>_amd64.deb

(Without git on the build machine, move `.gitmodules` away first: the submodule check needs git.)

Vitruvian's Qt has Haiku's platform plugin (`QT_QPA_PLATFORM=haiku;xcb`). With it the mouse-move and drag-and-drop workarounds in
`MainApplication::notify()` are needed, and they are switched on at run time when Qt's platform is "haiku"; with xcb nothing
changes. The Haiku MIDI client is not used (Linux builds use ALSA / JACK / PipeWire).
