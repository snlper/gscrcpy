#!/bin/bash

# опрашиваем телефон на предмет кодеков и полученный вывод
# заполняем ассоциативный массив
# красиво выдаём пользователю в виде наименования кодека и ускорения
declare -A CODEC_ARRAY
while IFS= read -r line; do
    CODEC_NAME=$(echo $line | sed -E 's/.*--video-codec=([^ ]+).*/\1/')
    CODEC_NAME="$CODEC_NAME $(echo $line | awk '{print $3}')"
    CODEC_STRING=$(echo $line | awk '{print $1 " " $2}')
    CODEC_ARRAY["$CODEC_NAME"]="$CODEC_STRING"
done < <(./scrcpy --list-encoders 2>/dev/null | grep '.*--video-codec=.*--video-encoder')
CODEC_VALUES=$(IFS='|'; echo "${!CODEC_ARRAY[*]}")

# выдаём возможные рендереры
RENDER_VALUES="opengl|opengles2|opengles|metal|software"

# гасить ли экран телефона
SCREEN_OFF_VALUES="yes|no"

# собираем в массив все пользовательские опции
SCRCPY_OPTIONS=$(zenity --forms \
    --separator=$'\n' \
    --add-combo="Codec" \
    --combo-values="$CODEC_VALUES" \
    --add-combo="Render" \
    --combo-values="$RENDER_VALUES" \
    --add-combo="Display off" \
    --combo-values="$SCREEN_OFF_VALUES")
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


./scrcpy ${SCRCPY_OPTIONS_A[@]}

exit 0
./scrcpy ${SCRCPY_OPTIONS_A[0]} ${SCRCPY_OPTIONS_A[1]} ${SCRCPY_OPTIONS_A[2]}
