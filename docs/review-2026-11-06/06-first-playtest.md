# v0.168 첫 3스테이지 플레이 관찰

**상태: 참가자 플레이 대기.** 관측자·탄막 요새·크라켄에서 처음 조작을 배울 때 어디에서 진행이 끊기는지 찾는 기록이다. 자동 검사와 고정 상태 캡처는 테스트 빌드의 동작·표시를 검증한다. 이 문서에 새 사용자 플레이 표본이 쌓인 뒤 체감과 난이도를 판단한다. [개선 실행 계획](../superpowers/plans/2026-11-06-parry-pierce-refinement.md)

## 플레이 시작

숙련 재도전은 프로젝트의 `ParryPierce0.168.exe`로 플레이하면 된다. 기존 저장·튜토리얼 본 기록과 분리한 **첫 플레이**는 다음 PowerShell 명령으로 임시 사본을 시작한다. 새 참가자마다 다시 실행해 각자의 새 저장을 사용한다. 조작 안내는 게임에서 자연스럽게 보이는 대로 진행한다.

```powershell
$repo = 'C:\AI 작업물\ParryPierce'
$session = Join-Path $env:TEMP ('ParryPierce-0168-play-' + [guid]::NewGuid().ToString('N'))
$userdata = Join-Path $session 'userdata'
New-Item -ItemType Directory -Path $session, $userdata | Out-Null
$exe = Join-Path $session 'ParryPierce0.168.exe'
Copy-Item -LiteralPath (Join-Path $repo 'ParryPierce0.168.exe') -Destination $exe
$originalAppData = $env:APPDATA
try {
    $env:APPDATA = $userdata
    Start-Process -FilePath $exe -WorkingDirectory $session
} finally {
    $env:APPDATA = $originalAppData
}
Write-Output (Join-Path $session 'logs\ParryPierce0.168_log.md')
```

종료 후 출력된 경로의 요약 로그를 확인한다. 세부 JSON은 임시 `userdata\Godot\app_userdata\Parry Pierce (prototype)\telemetry`에 있다. 판이 끝나야 기록이 생기므로 플레이 중 관찰은 시각을 간단히 메모한다. 숙련자가 기존 저장으로 재도전한 기록과 신규 참가자가 각 스테이지에 처음 도착한 기록은 나눠 집계한다.

## 볼 장면

| 스테이지 | 처음 읽어야 할 단서 | 시도 중 기록할 일 |
|---|---|---|
| 관측자 | 저격 점멸과 금탄, 패리 성공 뒤 조준 | 첫 예고를 알아챈 시각, 첫 우클릭, 첫 금탄 성공, 첫 드라이브 발사, 첫 유효 적중. 각각의 직전 실패 원인. |
| 탄막 요새 | 주포 탄의 돌진패리, 하단 바 개방 중/코어 노출 | 돌진패리 이후 쿨다운 회복을 알아챘는지, 봉인 중 드라이브를 썼는지, 노출 뒤 첫 유효 적중. |
| 크라켄 | 근접 예고와 다음 촉수 | 첫 요격 시도/성공, 다음 타의 예고 인지, 처음 이어서 요격한 횟수. |

| 참가자 ID | 신규/숙련 | 스테이지·시도 | 장착 코어 | 첫 유효 행동까지 | 결과 | 막힌 지점 및 근거 |
|---|---|---|---|---|---|---|
| — | — | — | — | — | — | v0.168 표본 미수집 |

결과는 `win`, `dead`, `restart`, `quit`을 분리한다. 클리어 시간은 `win`만 사용한다. 벽시계와 게임 시간은 별도 열에 기록한다. JSON의 `parry`/`parry_perfect`는 금탄 성공, `dash_parry`는 그중 돌진 중·직후 성공이다. 둘을 합산하면 중복된다. 적중 집계는 `hit_power`, 요격은 `hit_intercept`와 `hit_intercept_power` 및 해당 공격의 요격 표식을 확인한다. 첫 입력·발사와 실제 화면 인지는 현재 집계만으로 복원하기 어려우므로 영상 또는 관찰자 메모를 사용한다.

신규 플레이에서 반복되는 실패를 한 단계로 좁힌 뒤 다음 한 가지 변경을 제안한다. 예고를 놓치면 예고·시연, 패리 후 맞히지 못하면 조준 단서를 우선 검토한다. 표본이 적거나 결과가 엇갈리면 그 사실을 기록한다.
