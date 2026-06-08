#!/bin/bash

( adb wait-for-device ) | zenity --title="gscrcpi" --progress --text="Ожидание подключения устройства" --pulsate --auto-close

tail -f /dev/null | zenity --title=gscrcpi --progress --text="Сбор информации" --pulsate --auto-close &
SBOR=$!

ANDROID_VERSION=$(adb shell getprop ro.build.version.release)
if [ "$ANDROID_VERSION" -gt 10 ]; then
    declare -A AUDIO_CODEC_ARRAY
        while IFS= read -r line; do
            AUDIO_CODEC_NAME=$(echo $line | sed -E 's/.*--audio-codec=([^ ]+).*/\1/')
            AUDIO_CODEC_NAME="$AUDIO_CODEC_NAME $(echo $line | awk '{print $3}')"
            AUDIO_CODEC_STRING=$(echo $line | awk '{print $1 " " $2}')
            AUDIO_CODEC_ARRAY["$AUDIO_CODEC_NAME"]="$AUDIO_CODEC_STRING"
        done < <(./scrcpy --list-encoders 2>/dev/null | grep -v alias | grep '.*--audio-codec=.*--audio-encoder')
        AUDIO_CODEC_VALUES=$(IFS='|'; echo "${!AUDIO_CODEC_ARRAY[*]}")
        AUDIO_ADD_COMBO="--add-combo=Audio codec"
        AUDIO_COMBO_VALUES="--combo-values=$AUDIO_CODEC_VALUES"
fi

# опрашиваем телефон на предмет кодеков и полученный вывод
# заполняем ассоциативный массив
# красиво выдаём пользователю в виде наименования кодека и ускорения
declare -A CODEC_ARRAY
while IFS= read -r line; do
    CODEC_NAME=$(echo $line | sed -E 's/.*--video-codec=([^ ]+).*/\1/')
    CODEC_NAME="$CODEC_NAME $(echo $line | awk '{print $3}')"
    CODEC_STRING=$(echo $line | awk '{print $1 " " $2}')
    CODEC_ARRAY["$CODEC_NAME"]="$CODEC_STRING"
done < <(./scrcpy --list-encoders 2>/dev/null | grep -v alias | grep '.*--video-codec=.*--video-encoder')
CODEC_VALUES=$(IFS='|'; echo "${!CODEC_ARRAY[*]}")

# выдаём возможные рендереры
RENDER_VALUES="opengl|opengles2|opengles|metal|software"

# гасить ли экран телефона
SCREEN_OFF_VALUES="yes|no"

kill $SBOR

# собираем в массив все пользовательские опции
SCRCPY_OPTIONS=$(zenity --forms \
    --separator=$'\n' \
    --add-combo="Codec" \
    --combo-values="$CODEC_VALUES" \
    --add-combo="Render" \
    --combo-values="$RENDER_VALUES" \
    --add-combo="Display off" \
    --combo-values="$SCREEN_OFF_VALUES" \
    "$AUDIO_ADD_COMBO" \
    "$AUDIO_COMBO_VALUES")
# получаем код ошибки zenity
ZENITY_EXIT_CODE=$?

declare -a SCRCPY_OPTIONS_A
if [ "$ZENITY_EXIT_CODE" -eq 0 ]; then
    mapfile -t SCRCPY_OPTIONS_A <<< "$SCRCPY_OPTIONS"
else
    echo exit
    exit 0
fi

# переформатируем опции
# отдаём название кодека и возвращаем строку кодека
SCRCPY_OPTIONS_A[0]="${CODEC_ARRAY[${SCRCPY_OPTIONS_A[0]}]}"
# добавляем флаг рендера
SCRCPY_OPTIONS_A[1]="--render-driver=${SCRCPY_OPTIONS_A[1]}"
# отключаем экран
case "${SCRCPY_OPTIONS_A[2]}" in
    (yes)   SCRCPY_OPTIONS_A[2]="--turn-screen-off" ;;
    (no)    SCRCPY_OPTIONS_A[2]="" ;;
esac
# отдаём название аудиокодека и возвращаем строку аудиокодека
SCRCPY_OPTIONS_A[3]="${AUDIO_CODEC_ARRAY[${SCRCPY_OPTIONS_A[3]}]}"

echo "./scrcpy ${SCRCPY_OPTIONS_A[@]}"
