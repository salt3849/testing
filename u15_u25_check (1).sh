#!/bin/bash
# ============================================================
#  U-15 / U-25 통합 점검 스크립트
#  U-15 : 소유자가 존재하지 않는 파일 및 디렉터리 점검
#  U-25 : World Writable 파일 점검
#  대상 OS : Ubuntu / Debian
#  출처    : 주요정보통신기반시설 기술적 취약점 분석·평가 방법 상세가이드
# ============================================================

# ---------- 색상 정의 ----------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ---------- root 권한 확인 ----------
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}[ERROR] 이 스크립트는 root 권한으로 실행해야 합니다.${RESET}"
    echo -e "        ${CYAN}sudo ./u15_u25_check.sh${RESET}"
    exit 1
fi

# ---------- 결과 요약 변수 ----------
U15_RESULT="양호"
U25_RESULT="양호"

# ============================================================
#  공통 헤더 출력
# ============================================================
print_header() {
    echo ""
    echo -e "${CYAN}${BOLD}============================================================${RESET}"
    echo -e "${CYAN}${BOLD}   주요정보통신기반시설 취약점 점검 스크립트               ${RESET}"
    echo -e "${CYAN}${BOLD}   U-15 (파일/디렉터리 소유자) + U-25 (World Writable)    ${RESET}"
    echo -e "${CYAN}${BOLD}============================================================${RESET}"
    echo -e "  점검 일시 : $(date '+%Y-%m-%d %H:%M:%S')"
    echo -e "  점검 대상 : $(hostname)  [$(uname -o)]"
    echo -e "${CYAN}${BOLD}============================================================${RESET}"
    echo ""
}

# ============================================================
#  U-15 점검 : 소유자 없는 파일 및 디렉터리
# ============================================================
check_u15() {
    echo -e "${BOLD}┌─────────────────────────────────────────────────────────┐${RESET}"
    echo -e "${BOLD}│  U-15 : 파일 및 디렉터리 소유자 설정          [중요도:상] │${RESET}"
    echo -e "${BOLD}└─────────────────────────────────────────────────────────┘${RESET}"
    echo ""
    echo -e "${BOLD}[*] 소유자/그룹이 존재하지 않는 파일 및 디렉터리 검색 중...${RESET}"
    echo -e "    (시스템 전체 탐색 중이므로 잠시 시간이 걸릴 수 있습니다)"
    echo ""

    # nouser 또는 nogroup 파일 탐색 (-xdev: 현재 파일시스템만)
    NOUSER_FILES=$(find / \( -nouser -o -nogroup \) -xdev -ls 2>/dev/null)

    echo -e "${BOLD}[결과] 소유자/그룹 없는 파일 목록${RESET}"
    echo "------------------------------------------------------------"

    if [ -z "$NOUSER_FILES" ]; then
        echo -e "  ${GREEN}발견된 항목 없음${RESET}"
    else
        echo "$NOUSER_FILES" | while read -r line; do
            echo -e "  ${RED}[위험]${RESET} $line"
        done
        U15_RESULT="취약"
    fi

    echo "------------------------------------------------------------"
    echo ""

    # 판단
    if [ -z "$NOUSER_FILES" ]; then
        echo -e "  ${GREEN}${BOLD}[U-15 판단: 양호]${RESET} 소유자/그룹이 없는 파일 및 디렉터리가 존재하지 않습니다."
    else
        U15_RESULT="취약"
        COUNT=$(echo "$NOUSER_FILES" | wc -l)
        echo -e "  ${RED}${BOLD}[U-15 판단: 취약]${RESET} 소유자/그룹 없는 항목이 ${COUNT}개 발견되었습니다!"
        echo ""
        echo -e "${YELLOW}  ※ 조치 방법:${RESET}"
        echo -e "     1) 불필요한 파일/디렉터리 삭제:"
        echo -e "        ${CYAN}rm <파일명>  /  rm -r <디렉터리명>${RESET}"
        echo -e "     2) 사용 중인 파일이라면 소유자 변경:"
        echo -e "        ${CYAN}chown <사용자명> <파일명>${RESET}"
        echo -e "        ${CYAN}chgrp <그룹명>  <파일명>${RESET}"
    fi

    echo ""
}

# ============================================================
#  U-25 점검 : World Writable 파일
# ============================================================
check_u25() {
    echo -e "${BOLD}┌─────────────────────────────────────────────────────────┐${RESET}"
    echo -e "${BOLD}│  U-25 : World Writable 파일 점검              [중요도:상] │${RESET}"
    echo -e "${BOLD}└─────────────────────────────────────────────────────────┘${RESET}"
    echo ""
    echo -e "${BOLD}[*] 모든 사용자에게 쓰기 권한이 부여된 파일 검색 중...${RESET}"
    echo ""

    # perm -2 : other(others) 쓰기 비트가 설정된 파일
    # /proc, /sys 제외 (노이즈 방지)
    WW_FILES=$(find / -type f -perm -0002 \
        ! -path "/proc/*" \
        ! -path "/sys/*" \
        ! -path "/dev/*" \
        -exec ls -l {} \; 2>/dev/null)

    echo -e "${BOLD}[결과] World Writable 파일 목록${RESET}"
    echo "------------------------------------------------------------"

    if [ -z "$WW_FILES" ]; then
        echo -e "  ${GREEN}발견된 항목 없음${RESET}"
    else
        echo "$WW_FILES" | while read -r line; do
            echo -e "  ${RED}[위험]${RESET} $line"
        done
    fi

    echo "------------------------------------------------------------"
    echo ""

    # 판단
    if [ -z "$WW_FILES" ]; then
        echo -e "  ${GREEN}${BOLD}[U-25 판단: 양호]${RESET} World Writable 파일이 존재하지 않습니다."
    else
        U25_RESULT="취약"
        COUNT=$(echo "$WW_FILES" | wc -l)
        echo -e "  ${RED}${BOLD}[U-25 판단: 취약]${RESET} World Writable 파일이 ${COUNT}개 발견되었습니다!"
        echo ""
        echo -e "${YELLOW}  ※ 조치 방법:${RESET}"
        echo -e "     1) other 쓰기 권한 제거:"
        echo -e "        ${CYAN}chmod o-w <파일명>${RESET}"
        echo -e "     2) 불필요한 파일이면 삭제:"
        echo -e "        ${CYAN}rm <파일명>${RESET}"
        echo ""
        echo -e "${YELLOW}  ※ 참고:${RESET} world writable이 의도적으로 설정된 파일(공유 tmp 등)은"
        echo -e "           설정 이유를 문서화하면 '양호'로 판단할 수 있습니다."
    fi

    echo ""
}

# ============================================================
#  최종 요약
# ============================================================
print_summary() {
    echo -e "${CYAN}${BOLD}============================================================${RESET}"
    echo -e "${CYAN}${BOLD}                    점검 결과 요약                         ${RESET}"
    echo -e "${CYAN}${BOLD}============================================================${RESET}"
    echo ""

    # U-15 요약
    if [ "$U15_RESULT" = "양호" ]; then
        echo -e "  U-15  파일/디렉터리 소유자 설정   :  ${GREEN}${BOLD}[ 양호 ]${RESET}"
    else
        echo -e "  U-15  파일/디렉터리 소유자 설정   :  ${RED}${BOLD}[ 취약 ]${RESET}"
    fi

    # U-25 요약
    if [ "$U25_RESULT" = "양호" ]; then
        echo -e "  U-25  World Writable 파일 점검    :  ${GREEN}${BOLD}[ 양호 ]${RESET}"
    else
        echo -e "  U-25  World Writable 파일 점검    :  ${RED}${BOLD}[ 취약 ]${RESET}"
    fi

    echo ""
    echo -e "  점검 완료 시각 : $(date '+%Y-%m-%d %H:%M:%S')"
    echo -e "${CYAN}${BOLD}============================================================${RESET}"
    echo ""
}

# ============================================================
#  메인 실행
# ============================================================
print_header
check_u15
check_u25
print_summary
