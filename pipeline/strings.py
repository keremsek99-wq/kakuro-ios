"""Writes Kakuro/Localizable.xcstrings and Kakuro/InfoPlist.xcstrings.

    python pipeline/strings.py

Keys are the English source strings as Swift sees them (Int interpolations become %lld,
String interpolations %@). A key missing here still shows, in English.
Entries: key -> {lang: text}, or {lang: (one, other)} for plural forms.
"""

import json
import os

LANGS = ["tr", "de", "fr", "es", "ja", "ko"]

S = {
    # Tiers
    "Warm-up": dict(tr="Isınma", de="Aufwärmen", fr="Échauffement", es="Calentamiento", ja="ウォームアップ", ko="워밍업"),
    "Easy": dict(tr="Kolay", de="Leicht", fr="Facile", es="Fácil", ja="かんたん", ko="쉬움"),
    "Medium": dict(tr="Orta", de="Mittel", fr="Moyen", es="Medio", ja="ふつう", ko="보통"),
    "Hard": dict(tr="Zor", de="Schwer", fr="Difficile", es="Difícil", ja="むずかしい", ko="어려움"),

    # Street
    "Lunch %lld": dict(tr="Servis %lld", de="Mittag %lld", fr="Déjeuner %lld", es="Almuerzo %lld", ja="ランチ %lld", ko="점심 %lld"),
    "Daily special": dict(tr="Günün menüsü", de="Tagesgericht", fr="Plat du jour", es="Plato del día", ja="本日のおすすめ", ko="오늘의 메뉴"),
    "Daily done": dict(tr="Bugün tamam", de="Heute erledigt", fr="Fait aujourd'hui", es="Hecho hoy", ja="本日クリア", ko="오늘 완료"),
    "Harbor Street": dict(tr="Liman Sokağı", de="Hafenstraße", fr="Rue du Port", es="Calle del Puerto", ja="港通り", ko="항구 거리"),
    "Harbor Street · %lld lunches served": dict(
        tr="Liman Sokağı · %lld servis", de=("Hafenstraße · %lld Mittagessen serviert", "Hafenstraße · %lld Mittagessen serviert"),
        fr=("Rue du Port · %lld déjeuner servi", "Rue du Port · %lld déjeuners servis"),
        es=("Calle del Puerto · %lld almuerzo servido", "Calle del Puerto · %lld almuerzos servidos"),
        ja="港通り · %lld 食ごちそうさま", ko="항구 거리 · 점심 %lld번 대접",
        en=("Harbor Street · %lld lunch served", "Harbor Street · %lld lunches served")),
    "Open the counter": dict(tr="Tezgâhı aç", de="Theke öffnen", fr="Ouvrir le comptoir", es="Abrir el mostrador", ja="お店をひらく", ko="가게 열기"),
    "Back to the counter": dict(tr="Tezgâha dön", de="Zurück an die Theke", fr="Retour au comptoir", es="Volver al mostrador", ja="お店にもどる", ko="가게로 돌아가기"),
    "Back to the street": dict(tr="Sokağa dön", de="Zurück zur Straße", fr="Retour à la rue", es="Volver a la calle", ja="通りにもどる", ko="거리로 돌아가기"),
    "%lld hints": dict(tr="%lld ipucu", de=("%lld Tipp", "%lld Tipps"), fr=("%lld indice", "%lld indices"), es=("%lld pista", "%lld pistas"),
                       ja="ヒント %lld", ko="힌트 %lld개", en=("%lld hint", "%lld hints")),
    "+%lld hints": dict(tr="+%lld ipucu", de=("+%lld Tipp", "+%lld Tipps"), fr=("+%lld indice", "+%lld indices"), es=("+%lld pista", "+%lld pistas"),
                        ja="ヒント +%lld", ko="힌트 +%lld개", en=("+%lld hint", "+%lld hints")),
    "%lld hints left": dict(tr="%lld ipucu kaldı", de=("%lld Tipp übrig", "%lld Tipps übrig"), fr=("%lld indice restant", "%lld indices restants"),
                            es=("Queda %lld pista", "Quedan %lld pistas"), ja="ヒント残り %lld", ko="힌트 %lld개 남음", en=("%lld hint left", "%lld hints left")),
    "%lld day streak": dict(tr="%lld günlük seri", de=("%lld Tag in Folge", "%lld Tage in Folge"), fr=("%lld jour d'affilée", "%lld jours d'affilée"),
                            es=("%lld día seguido", "%lld días seguidos"), ja="%lld 日連続", ko="%lld일 연속", en=("%lld day streak", "%lld day streak")),
    "Lunch %lld, served, %lld stars": dict(tr="Servis %1$lld, servis edildi, %2$lld yıldız", de="Mittag %1$lld, serviert, %2$lld Sterne",
                                           fr="Déjeuner %1$lld, servi, %2$lld étoiles", es="Almuerzo %1$lld, servido, %2$lld estrellas",
                                           ja="ランチ %1$lld、クリア、星 %2$lld", ko="점심 %1$lld, 완료, 별 %2$lld개"),
    "Lunch %lld, play": dict(tr="Servis %lld, oyna", de="Mittag %lld, spielen", fr="Déjeuner %lld, jouer", es="Almuerzo %lld, jugar", ja="ランチ %lld、あそぶ", ko="점심 %lld, 플레이"),
    "Lunch %lld, not open yet": dict(tr="Servis %lld, henüz açılmadı", de="Mittag %lld, noch geschlossen", fr="Déjeuner %lld, pas encore ouvert",
                                     es="Almuerzo %lld, aún no abierto", ja="ランチ %lld、まだ準備中", ko="점심 %lld, 아직 준비 중"),
    "How to play": dict(tr="Nasıl oynanır", de="So wird gespielt", fr="Comment jouer", es="Cómo jugar", ja="あそびかた", ko="플레이 방법"),
    "Remove ads": dict(tr="Reklamları kaldır", de="Werbung entfernen", fr="Supprimer les pubs", es="Quitar anuncios", ja="広告を消す", ko="광고 제거"),
    "Remove ads · %@": dict(tr="Reklamları kaldır · %@", de="Werbung entfernen · %@", fr="Supprimer les pubs · %@", es="Quitar anuncios · %@", ja="広告を消す · %@", ko="광고 제거 · %@"),
    "Settings": dict(tr="Ayarlar", de="Einstellungen", fr="Réglages", es="Ajustes", ja="設定", ko="설정"),
    "Done": dict(tr="Bitti", de="Fertig", fr="OK", es="Listo", ja="完了", ko="완료"),
    "Back": dict(tr="Geri", de="Zurück", fr="Retour", es="Atrás", ja="もどる", ko="뒤로"),
    "OK": dict(tr="Tamam", de="OK", fr="OK", es="OK", ja="OK", ko="확인"),

    # Game
    "Undo": dict(tr="Geri al", de="Zurück", fr="Annuler", es="Deshacer", ja="もどす", ko="되돌리기"),
    "Erase": dict(tr="Sil", de="Löschen", fr="Effacer", es="Borrar", ja="けす", ko="지우기"),
    "Hint": dict(tr="İpucu", de="Tipp", fr="Indice", es="Pista", ja="ヒント", ko="힌트"),
    "Time %@": dict(tr="Süre %@", de="Zeit %@", fr="Temps %@", es="Tiempo %@", ja="時間 %@", ko="시간 %@"),
    "Tap a plate. Every guest wants an exact total, and never the same dish twice.": dict(
        tr="Bir tabağa dokun. Her misafir tam bir toplam ister, aynı yemeği iki kez asla.",
        de="Tippe auf einen Teller. Jeder Gast will eine genaue Summe und nie zweimal dasselbe Gericht.",
        fr="Touchez une assiette. Chaque client veut un total exact, et jamais deux fois le même plat.",
        es="Toca un plato. Cada cliente quiere un total exacto y nunca el mismo plato dos veces.",
        ja="お皿をタップ。お客さんはぴったりの合計がほしくて、同じ料理は二度食べません。",
        ko="접시를 눌러요. 손님마다 정확한 합계를 원하고, 같은 요리는 두 번 먹지 않아요."),
    "%lld plates": dict(tr="%lld tabakta", de=("in %lld Teller", "in %lld Tellern"), fr=("en %lld assiette", "en %lld assiettes"),
                        es=("en %lld plato", "en %lld platos"), ja="%lld 皿で", ko="접시 %lld개", en=("in %lld plate", "in %lld plates")),
    "full!": dict(tr="doydu!", de="satt!", fr="rassasié !", es="¡lleno!", ja="まんぷく！", ko="배불러요!"),
    "too much": dict(tr="fazla", de="zu viel", fr="trop", es="demasiado", ja="多すぎ", ko="너무 많아요"),
    "%lld to go": dict(tr="%lld kaldı", de="noch %lld", fr="reste %lld", es="faltan %lld", ja="あと %lld", ko="%lld 남음"),
    "%lld ways": dict(tr="%lld yol", de=("%lld Weg", "%lld Wege"), fr=("%lld façon", "%lld façons"), es=("%lld forma", "%lld formas"),
                      ja="%lld 通り", ko="%lld가지", en=("%lld way", "%lld ways")),
    "Notes on": dict(tr="Notlar açık", de="Notizen an", fr="Notes activées", es="Notas activadas", ja="メモ オン", ko="메모 켜짐"),
    "Notes off": dict(tr="Notlar kapalı", de="Notizen aus", fr="Notes désactivées", es="Notas desactivadas", ja="メモ オフ", ko="메모 꺼짐"),
    "Everyone's full!": dict(tr="Herkes doydu!", de="Alle sind satt!", fr="Tout le monde est rassasié !", es="¡Todos están llenos!", ja="みんなまんぷく！", ko="모두 배불러요!"),
    "%lld of 3 stars": dict(tr="3 yıldızdan %lld", de="%lld von 3 Sternen", fr="%lld étoiles sur 3", es="%lld de 3 estrellas", ja="星 %lld / 3", ko="별 3개 중 %lld개"),
    "time": dict(tr="süre", de="Zeit", fr="temps", es="tiempo", ja="時間", ko="시간"),
    "new best": dict(tr="yeni rekor", de="neuer Rekord", fr="record", es="récord", ja="自己ベスト", ko="신기록"),
    "hints": dict(tr="ipucu", de="Tipps", fr="indices", es="pistas", ja="ヒント", ko="힌트"),
    "slips": dict(tr="hata", de="Fehler", fr="erreurs", es="errores", ja="ミス", ko="실수"),
    "No hints next time earns another star.": dict(
        tr="Bir dahakine ipucusuz bitirirsen bir yıldız daha.", de="Ohne Tipps gibt es beim nächsten Mal einen Stern mehr.",
        fr="Sans indice la prochaine fois, une étoile de plus.", es="Sin pistas la próxima vez, una estrella más.",
        ja="次はヒントなしで星がもうひとつ。", ko="다음에 힌트 없이 풀면 별 하나 더."),
    "No wrong digits next time earns another star.": dict(
        tr="Bir dahakine hatasız bitirirsen bir yıldız daha.", de="Ohne falsche Ziffern gibt es beim nächsten Mal einen Stern mehr.",
        fr="Sans erreur la prochaine fois, une étoile de plus.", es="Sin errores la próxima vez, una estrella más.",
        ja="次はミスなしで星がもうひとつ。", ko="다음에 실수 없이 풀면 별 하나 더."),
    "Next lunch · %lld": dict(tr="Sonraki servis · %lld", de="Nächstes Mittag · %lld", fr="Déjeuner suivant · %lld", es="Siguiente almuerzo · %lld", ja="次のランチ · %lld", ko="다음 점심 · %lld"),
    "Today's leaderboard": dict(tr="Bugünün sıralaması", de="Heutige Bestenliste", fr="Classement du jour", es="Clasificación de hoy", ja="今日のランキング", ko="오늘의 순위"),
    "Leaderboards": dict(tr="Sıralamalar", de="Bestenlisten", fr="Classements", es="Clasificaciones", ja="ランキング", ko="순위표"),
    "That plate was wrong. It should be %lld.": dict(
        tr="O tabak yanlıştı. %lld olmalı.", de="Dieser Teller war falsch. Es muss %lld sein.", fr="Cette assiette était fausse. Il faut %lld.",
        es="Ese plato estaba mal. Debe ser %lld.", ja="そのお皿はちがいました。正しくは %lld。", ko="그 접시는 틀렸어요. %lld이어야 해요."),
    "Across, %lld plates make %lld.": dict(
        tr="Yatayda %1$lld tabak %2$lld eder.", de="Waagrecht ergeben %1$lld Teller %2$lld.", fr="À l'horizontale, %1$lld assiettes font %2$lld.",
        es="En horizontal, %1$lld platos suman %2$lld.", ja="ヨコは %1$lld 皿で %2$lld。", ko="가로로 접시 %1$lld개가 %2$lld이에요."),
    "Down, %lld plates make %lld.": dict(
        tr="Dikeyde %1$lld tabak %2$lld eder.", de="Senkrecht ergeben %1$lld Teller %2$lld.", fr="À la verticale, %1$lld assiettes font %2$lld.",
        es="En vertical, %1$lld platos suman %2$lld.", ja="タテは %1$lld 皿で %2$lld。", ko="세로로 접시 %1$lld개가 %2$lld이에요."),
    "Only %lld fits both.": dict(tr="İkisine de yalnızca %lld uyar.", de="Nur %lld passt zu beiden.", fr="Seul %lld convient aux deux.",
                                 es="Solo %lld sirve para ambos.", ja="両方に合うのは %lld だけ。", ko="둘 다 맞는 건 %lld뿐이에요."),
    "The guests around this plate rule out every other digit. It has to be %lld.": dict(
        tr="Bu tabağın etrafındaki misafirler diğer bütün rakamları eliyor. %lld olmak zorunda.",
        de="Die Gäste um diesen Teller schließen jede andere Ziffer aus. Es muss %lld sein.",
        fr="Les clients autour de cette assiette excluent tous les autres chiffres. Ce doit être %lld.",
        es="Los clientes alrededor de este plato descartan cualquier otro dígito. Tiene que ser %lld.",
        ja="このお皿のまわりのお客さんで、ほかの数字はぜんぶ消えます。%lld しかありません。",
        ko="이 접시 주변 손님들 때문에 다른 숫자는 모두 안 돼요. %lld이어야 해요."),
    "Kakuro grid, %lld by %lld": dict(tr="Kakuro tahtası, %1$lld × %2$lld", de="Kakuro-Raster, %1$lld mal %2$lld", fr="Grille de kakuro, %1$lld sur %2$lld",
                                      es="Cuadrícula de kakuro, %1$lld por %2$lld", ja="カックロ盤 %1$lld × %2$lld", ko="카쿠로 판 %1$lld × %2$lld"),
    "Otto the otter": dict(tr="Su samuru Otto", de="Otto, der Otter", fr="Otto la loutre", es="Otto la nutria", ja="カワウソのオットー", ko="수달 오토"),

    "Start here.": dict(tr="Buradan başla.", de="Fang hier an.", fr="Commencez ici.", es="Empieza aquí.", ja="ここから始めよう。", ko="여기서 시작해요."),
    "Which digit fits both?": dict(tr="İkisine de hangi rakam uyar?", de="Welche Ziffer passt zu beiden?", fr="Quel chiffre convient aux deux ?",
                                   es="¿Qué dígito sirve para ambos?", ja="両方に合う数字はどれ？", ko="둘 다 맞는 숫자는 뭘까요?"),
    "Notes on. Hold a plate to note every digit that still fits.": dict(
        tr="Notlar açık. Uyan bütün rakamları not almak için bir tabağa basılı tut.",
        de="Notizen an. Halte einen Teller gedrückt, um jede passende Ziffer zu notieren.",
        fr="Notes activées. Maintenez une assiette pour noter chaque chiffre qui convient.",
        es="Notas activadas. Mantén pulsado un plato para anotar cada dígito que encaja.",
        ja="メモ オン。お皿を長押しすると、入る数字をぜんぶメモします。",
        ko="메모 켜짐. 접시를 길게 누르면 들어갈 수 있는 숫자를 모두 적어요."),
    "Hold a plate to note every digit that still fits.": dict(
        tr="Bir tabağa basılı tut, hâlâ uyan bütün rakamlar not alınsın.", de="Halte einen Teller gedrückt, um jede noch passende Ziffer zu notieren.",
        fr="Maintenez une assiette pour noter chaque chiffre qui convient encore.", es="Mantén pulsado un plato para anotar cada dígito que aún encaja.",
        ja="お皿を長押しすると、まだ入る数字をぜんぶメモします。", ko="접시를 길게 누르면 아직 들어갈 수 있는 숫자를 모두 적어요."),
    "+%lld hint for today's special": dict(
        tr="Günün menüsü için +%lld ipucu", de=("+%lld Tipp fürs Tagesgericht", "+%lld Tipps fürs Tagesgericht"),
        fr=("+%lld indice pour le plat du jour", "+%lld indices pour le plat du jour"),
        es=("+%lld pista por el plato del día", "+%lld pistas por el plato del día"),
        ja="本日のおすすめでヒント +%lld", ko="오늘의 메뉴 보상 힌트 +%lld개",
        en=("+%lld hint for today's special", "+%lld hints for today's special")),
    "Sounds": dict(tr="Sesler", de="Töne", fr="Sons", es="Sonidos", ja="サウンド", ko="소리"),
    "Jump to the next plate": dict(tr="Sonraki tabağa geç", de="Zum nächsten Teller springen", fr="Passer à l'assiette suivante",
                                   es="Saltar al siguiente plato", ja="次のお皿へ移動", ko="다음 접시로 이동"),

    # Hint shop
    "Hints": dict(tr="İpuçları", de="Tipps", fr="Indices", es="Pistas", ja="ヒント", ko="힌트"),
    "You have %lld hints.": dict(tr="%lld ipucun var.", de=("Du hast %lld Tipp.", "Du hast %lld Tipps."), fr=("Vous avez %lld indice.", "Vous avez %lld indices."),
                                 es=("Tienes %lld pista.", "Tienes %lld pistas."), ja="ヒントは %lld 個。", ko="힌트가 %lld개 있어요.",
                                 en=("You have %lld hint.", "You have %lld hints.")),
    "A hint fills one plate and explains why it has to be that digit.": dict(
        tr="Bir ipucu bir tabağı doldurur ve neden o rakam olması gerektiğini açıklar.",
        de="Ein Tipp füllt einen Teller und erklärt, warum es genau diese Ziffer sein muss.",
        fr="Un indice remplit une assiette et explique pourquoi c'est ce chiffre.",
        es="Una pista llena un plato y explica por qué tiene que ser ese dígito.",
        ja="ヒントはお皿をひとつうめて、その数字になる理由を教えます。",
        ko="힌트는 접시 하나를 채우고 왜 그 숫자인지 알려줘요."),
    "Watch an ad": dict(tr="Reklam izle", de="Werbung ansehen", fr="Regarder une pub", es="Ver un anuncio", ja="広告を見る", ko="광고 보기"),
    "The ad was closed early, so no hints this time.": dict(
        tr="Reklam erken kapandı, bu sefer ipucu yok.", de="Die Werbung wurde zu früh geschlossen, diesmal also keine Tipps.",
        fr="La pub a été fermée trop tôt, pas d'indice cette fois.", es="El anuncio se cerró antes de tiempo, así que esta vez no hay pistas.",
        ja="広告が途中で閉じられたので、今回はヒントなしです。", ko="광고가 일찍 닫혀서 이번에는 힌트가 없어요."),
    "No ad is ready right now. Try again in a moment.": dict(
        tr="Şu an hazır reklam yok. Birazdan tekrar dene.", de="Gerade ist keine Werbung bereit. Versuch es gleich noch einmal.",
        fr="Aucune pub n'est prête. Réessayez dans un instant.", es="Ahora no hay ningún anuncio listo. Inténtalo en un momento.",
        ja="いま見られる広告がありません。少ししてからもう一度どうぞ。", ko="지금은 준비된 광고가 없어요. 잠시 후 다시 해 보세요."),

    # No ads
    "No more ads between puzzles": dict(tr="Bulmacalar arasında artık reklam yok", de="Keine Werbung mehr zwischen den Rätseln",
                                        fr="Plus de pubs entre les puzzles", es="Sin anuncios entre puzles", ja="パズルの合間の広告をなくす", ko="퍼즐 사이 광고 없애기"),
    "One purchase, yours for good on every device with this Apple ID. Ads you choose to watch for extra hints stay available.": dict(
        tr="Tek seferlik satın alma, bu Apple kimliğindeki her cihazda kalıcı. Ekstra ipucu için isteyerek izlediğin reklamlar yine kullanılabilir.",
        de="Ein Kauf, für immer auf jedem Gerät mit dieser Apple-ID. Werbung, die du für Extra-Tipps ansiehst, bleibt verfügbar.",
        fr="Un seul achat, valable pour toujours sur chaque appareil de cet identifiant Apple. Les pubs que vous choisissez de regarder pour des indices restent disponibles.",
        es="Una sola compra, para siempre en todos los dispositivos con este Apple ID. Los anuncios que elijas ver para conseguir pistas siguen disponibles.",
        ja="一度の購入で、この Apple Account のすべてのデバイスでずっと有効。ヒントのために自分で選んで見る広告はそのまま使えます。",
        ko="한 번 구매로 이 Apple 계정의 모든 기기에서 계속 적용돼요. 힌트를 받으려고 직접 보는 광고는 그대로 이용할 수 있어요."),
    "Ads are off.": dict(tr="Reklamlar kapalı.", de="Werbung ist aus.", fr="Les pubs sont désactivées.", es="Los anuncios están desactivados.", ja="広告はオフです。", ko="광고가 꺼졌어요."),
    "Ads are off on this device.": dict(tr="Bu cihazda reklamlar kapalı.", de="Auf diesem Gerät ist die Werbung aus.", fr="Les pubs sont désactivées sur cet appareil.",
                                        es="Los anuncios están desactivados en este dispositivo.", ja="この端末では広告はオフです。", ko="이 기기에서는 광고가 꺼졌어요."),
    "Restore purchase": dict(tr="Satın alımı geri yükle", de="Kauf wiederherstellen", fr="Restaurer l'achat", es="Restaurar compra", ja="購入を復元", ko="구매 복원"),
    "No purchase to restore for this Apple ID.": dict(tr="Bu Apple kimliği için geri yüklenecek satın alım yok.", de="Für diese Apple-ID gibt es keinen Kauf zum Wiederherstellen.",
                                                      fr="Aucun achat à restaurer pour cet identifiant Apple.", es="No hay compras que restaurar para este Apple ID.",
                                                      ja="この Apple Account に復元できる購入はありません。", ko="이 Apple 계정으로 복원할 구매가 없어요."),
    "The App Store can't be reached right now. Try again in a moment.": dict(
        tr="App Store'a şu an ulaşılamıyor. Birazdan tekrar dene.", de="Der App Store ist gerade nicht erreichbar. Versuch es gleich noch einmal.",
        fr="L'App Store est injoignable pour le moment. Réessayez dans un instant.", es="Ahora no se puede conectar con el App Store. Inténtalo en un momento.",
        ja="いま App Store に接続できません。少ししてからもう一度どうぞ。", ko="지금 App Store에 연결할 수 없어요. 잠시 후 다시 해 보세요."),
    "The purchase didn't go through. Nothing was charged.": dict(
        tr="Satın alma tamamlanmadı. Ücret alınmadı.", de="Der Kauf hat nicht geklappt. Es wurde nichts berechnet.",
        fr="L'achat n'a pas abouti. Rien n'a été facturé.", es="La compra no se completó. No se ha cobrado nada.",
        ja="購入できませんでした。請求はされていません。", ko="구매가 완료되지 않았어요. 결제되지 않았어요."),

    # Settings
    "Show wrong digits in red": dict(tr="Yanlış rakamları kırmızı göster", de="Falsche Ziffern rot anzeigen", fr="Afficher les chiffres faux en rouge",
                                     es="Mostrar dígitos incorrectos en rojo", ja="まちがった数字を赤で表示", ko="틀린 숫자를 빨간색으로 표시"),
    "Off: only repeats and wrong sums are marked, as on paper.": dict(
        tr="Kapalı: kâğıttaki gibi yalnızca tekrarlar ve yanlış toplamlar işaretlenir.",
        de="Aus: Nur Wiederholungen und falsche Summen werden markiert, wie auf Papier.",
        fr="Désactivé : seuls les doublons et les sommes fausses sont signalés, comme sur papier.",
        es="Desactivado: solo se marcan repeticiones y sumas incorrectas, como en papel.",
        ja="オフ：紙と同じく、重複と合計ちがいだけを表示します。", ko="끄기: 종이처럼 중복과 틀린 합계만 표시해요."),
    "Ad privacy choices": dict(tr="Reklam gizlilik seçenekleri", de="Werbe-Datenschutz", fr="Choix de confidentialité des pubs",
                               es="Opciones de privacidad de anuncios", ja="広告のプライバシー設定", ko="광고 개인정보 선택"),
    "Version": dict(tr="Sürüm", de="Version", fr="Version", es="Versión", ja="バージョン", ko="버전"),
    "Ad tracking": dict(tr="Reklam takibi", de="Werbe-Tracking", fr="Suivi publicitaire", es="Seguimiento de anuncios", ja="広告トラッキング", ko="광고 추적"),
    "You can change tracking for this app in iOS Settings, under Privacy & Security, Tracking.": dict(
        tr="Bu uygulamanın takip iznini iOS Ayarlar'da, Gizlilik ve Güvenlik > Takip bölümünden değiştirebilirsin.",
        de="Du kannst das Tracking für diese App in den iOS-Einstellungen unter Datenschutz & Sicherheit > Tracking ändern.",
        fr="Vous pouvez modifier le suivi de cette app dans Réglages iOS, Confidentialité et sécurité > Suivi.",
        es="Puedes cambiar el seguimiento de esta app en Ajustes de iOS, en Privacidad y seguridad > Seguimiento.",
        ja="このアプリのトラッキングは、iOS の設定の「プライバシーとセキュリティ」>「トラッキング」で変更できます。",
        ko="이 앱의 추적 설정은 iOS 설정의 개인정보 보호 및 보안 > 추적에서 바꿀 수 있어요."),

    # How to play
    "Put a digit from 1 to 9 on every plate.": dict(tr="Her tabağa 1'den 9'a bir rakam koy.", de="Leg auf jeden Teller eine Ziffer von 1 bis 9.",
                                                    fr="Mettez un chiffre de 1 à 9 sur chaque assiette.", es="Pon un dígito del 1 al 9 en cada plato.",
                                                    ja="すべてのお皿に 1〜9 の数字をひとつ置きます。", ko="모든 접시에 1부터 9까지 숫자를 하나씩 놓아요."),
    "Each guest wants the plates in front of them to add up to their number: across for the guest on the left, down for the guest above.": dict(
        tr="Her misafir önündeki tabakların toplamının kendi sayısı olmasını ister: soldaki misafir için yatay, üstteki için dikey.",
        de="Jeder Gast will, dass die Teller vor ihm seine Zahl ergeben: waagrecht für den Gast links, senkrecht für den Gast oben.",
        fr="Chaque client veut que les assiettes devant lui fassent son nombre : à l'horizontale pour le client de gauche, à la verticale pour celui du dessus.",
        es="Cada cliente quiere que los platos frente a él sumen su número: en horizontal para el de la izquierda, en vertical para el de arriba.",
        ja="お客さんは、目の前のお皿の合計が自分の数字になってほしい。左のお客さんはヨコ、上のお客さんはタテ。",
        ko="손님은 앞에 놓인 접시의 합이 자기 숫자가 되길 원해요. 왼쪽 손님은 가로, 위쪽 손님은 세로."),
    "No guest takes the same dish twice. 4 from two plates is 1 + 3, never 2 + 2.": dict(
        tr="Hiçbir misafir aynı yemeği iki kez almaz. İki tabaktan 4, 1 + 3'tür; asla 2 + 2 değil.",
        de="Kein Gast nimmt dasselbe Gericht zweimal. 4 aus zwei Tellern ist 1 + 3, nie 2 + 2.",
        fr="Aucun client ne prend deux fois le même plat. 4 en deux assiettes, c'est 1 + 3, jamais 2 + 2.",
        es="Ningún cliente repite plato. 4 en dos platos es 1 + 3, nunca 2 + 2.",
        ja="同じ料理は二度とりません。2 皿で 4 なら 1 + 3。2 + 2 はだめ。",
        ko="같은 요리는 두 번 먹지 않아요. 접시 두 개로 4는 1 + 3, 2 + 2는 안 돼요."),
    "Tap a plate and Otto tells you what its two guests still need. Bright keys still fit.": dict(
        tr="Bir tabağa dokun, Otto iki misafirinin daha neye ihtiyacı olduğunu söylesin. Parlak tuşlar hâlâ uyar.",
        de="Tippe auf einen Teller und Otto sagt dir, was seine zwei Gäste noch brauchen. Helle Tasten passen noch.",
        fr="Touchez une assiette et Otto vous dit ce qu'il manque à ses deux clients. Les touches claires conviennent encore.",
        es="Toca un plato y Otto te dice qué les falta a sus dos clientes. Las teclas brillantes todavía encajan.",
        ja="お皿をタップすると、オットーが 2 人のお客さんにあと何が必要か教えてくれます。明るいキーはまだ使えます。",
        ko="접시를 누르면 오토가 두 손님에게 무엇이 더 필요한지 알려줘요. 밝은 키는 아직 들어갈 수 있어요."),
    "Stuck? A hint fills one plate and tells you why it has to be that digit.": dict(
        tr="Takıldın mı? Bir ipucu bir tabağı doldurur ve neden o rakam olduğunu söyler.",
        de="Festgefahren? Ein Tipp füllt einen Teller und sagt dir, warum es diese Ziffer sein muss.",
        fr="Bloqué ? Un indice remplit une assiette et vous dit pourquoi c'est ce chiffre.",
        es="¿Atascado? Una pista llena un plato y te dice por qué tiene que ser ese dígito.",
        ja="こまったら？ヒントがお皿をひとつうめて、その数字になる理由を教えます。",
        ko="막혔나요? 힌트가 접시 하나를 채우고 왜 그 숫자인지 알려줘요."),
    # Daily reminder
    "Today's special is ready": dict(tr="Günün menüsü hazır", de="Das Tagesgericht ist fertig", fr="Le plat du jour est prêt", es="El plato del día está listo", ja="本日のおすすめができました", ko="오늘의 메뉴가 준비됐어요"),
    "Otto saved you a seat. Keep your %lld day streak going.": dict(
        tr="Otto sana yer ayırdı. %lld günlük serini sürdür.",
        de=("Otto hält dir einen Platz frei. Halte deine Serie von %lld Tag.", "Otto hält dir einen Platz frei. Halte deine Serie von %lld Tagen."),
        fr=("Otto t'a gardé une place. Garde ta série de %lld jour.", "Otto t'a gardé une place. Garde ta série de %lld jours."),
        es=("Otto te guardó un sitio. Mantén tu racha de %lld día.", "Otto te guardó un sitio. Mantén tu racha de %lld días."),
        ja="オットーが席をとっておいたよ。%lld 日連続をつづけよう。", ko="오토가 자리를 맡아 뒀어요. %lld일 연속 기록을 이어가요.",
        en=("Otto saved you a seat. Keep your %lld day streak going.", "Otto saved you a seat. Keep your %lld day streak going.")),
    "Otto saved you a seat at the counter.": dict(tr="Otto sana tezgâhta yer ayırdı.", de="Otto hält dir einen Platz an der Theke frei.", fr="Otto t'a gardé une place au comptoir.",
                                                  es="Otto te guardó un sitio en el mostrador.", ja="オットーがカウンターに席をとっておいたよ。", ko="오토가 카운터에 자리를 맡아 뒀어요."),
    "Daily special reminder": dict(tr="Günün menüsü hatırlatması", de="Erinnerung ans Tagesgericht", fr="Rappel du plat du jour", es="Recordatorio del plato del día", ja="本日のおすすめのお知らせ", ko="오늘의 메뉴 알림"),
    "One nudge in the evening, only on days the special is still waiting.": dict(
        tr="Akşam tek bir hatırlatma, yalnızca menü hâlâ bekliyorsa.", de="Abends ein kurzer Hinweis, nur wenn das Tagesgericht noch wartet.",
        fr="Un petit rappel le soir, seulement si le plat du jour attend encore.", es="Un aviso por la tarde, solo los días en que el plato aún espera.",
        ja="おすすめがまだのときだけ、夕方に一度お知らせします。", ko="메뉴가 아직 남아 있는 날에만 저녁에 한 번 알려줘요."),
    "Notifications are off": dict(tr="Bildirimler kapalı", de="Mitteilungen sind aus", fr="Les notifications sont désactivées", es="Las notificaciones están desactivadas", ja="通知がオフです", ko="알림이 꺼져 있어요"),
    "Open Settings": dict(tr="Ayarları aç", de="Einstellungen öffnen", fr="Ouvrir Réglages", es="Abrir Ajustes", ja="設定をひらく", ko="설정 열기"),
    "Turn on notifications for Otto's Counter in iOS Settings to get the reminder.": dict(
        tr="Hatırlatma için iOS Ayarlar'da Otto's Counter bildirimlerini aç.", de="Aktiviere in den iOS-Einstellungen Mitteilungen für Otto's Counter, um die Erinnerung zu bekommen.",
        fr="Active les notifications d'Otto's Counter dans les Réglages iOS pour recevoir le rappel.", es="Activa las notificaciones de Otto's Counter en Ajustes de iOS para recibir el aviso.",
        ja="お知らせを受け取るには、iOSの設定でOtto's Counterの通知をオンにしてください。", ko="알림을 받으려면 iOS 설정에서 Otto's Counter 알림을 켜 주세요."),
    "Otto will nudge you tomorrow evening if the special is still waiting.": dict(
        tr="Menü hâlâ bekliyorsa Otto yarın akşam hatırlatacak.", de="Otto erinnert dich morgen Abend, falls das Tagesgericht noch wartet.",
        fr="Otto te le rappellera demain soir si le plat du jour attend encore.", es="Otto te avisará mañana por la tarde si el plato aún espera.",
        ja="おすすめがまだなら、明日の夕方にオットーがお知らせします。", ko="메뉴가 남아 있으면 내일 저녁에 오토가 알려줄게요."),
    "Remind me tomorrow": dict(tr="Yarın hatırlat", de="Morgen erinnern", fr="Me le rappeler demain", es="Recuérdamelo mañana", ja="明日お知らせ", ko="내일 알려줘"),

    "New on the menu: %lld by %lld lunches. Same rules, more guests.": dict(
        tr="Yeni boyut %1$lld × %2$lld. Kurallar aynı, misafir daha çok.", de="Neu auf der Karte: Mittagessen mit %1$lld mal %2$lld. Gleiche Regeln, mehr Gäste.",
        fr="Nouveau au menu : des déjeuners de %1$lld sur %2$lld. Mêmes règles, plus de clients.", es="Nuevo en el menú: almuerzos de %1$lld por %2$lld. Mismas reglas, más clientes.",
        ja="新メニュー：%1$lld×%2$lld のランチ。ルールは同じ、お客さんがふえるよ。", ko="새 메뉴: %1$lld×%2$lld 점심. 규칙은 같고 손님이 더 많아요."),

    # Regulars
    "Regulars": dict(tr="Müdavimler", de="Stammgäste", fr="Habitués", es="Clientes fijos", ja="常連さん", ko="단골손님"),
    "Regulars, %lld of %lld": dict(tr="Müdavimler, %1$lld / %2$lld", de="Stammgäste, %1$lld von %2$lld", fr="Habitués, %1$lld sur %2$lld",
                                   es="Clientes fijos, %1$lld de %2$lld", ja="常連さん %1$lld / %2$lld", ko="단골손님 %2$lld명 중 %1$lld명"),
    "New regular: %@": dict(tr="Yeni müdavim: %@", de="Neuer Stammgast: %@", fr="Nouvel habitué : %@", es="Nuevo cliente fijo: %@", ja="新しい常連さん：%@", ko="새 단골손님: %@"),
    "Joins at %lld lunches": dict(tr="%lld servis sonra gelir", de=("Kommt nach %lld Mittagessen", "Kommt nach %lld Mittagessen"),
                                  fr=("Arrive après %lld déjeuner", "Arrive après %lld déjeuners"), es=("Llega a los %lld almuerzo", "Llega a los %lld almuerzos"),
                                  ja="ランチ %lld 回で来店", ko="점심 %lld번째에 와요", en=("Joins at %lld lunch", "Joins at %lld lunches")),
    "%lld more lunches until the next regular.": dict(
        tr="Sıradaki müdavime %lld servis kaldı.", de=("Noch %lld Mittagessen bis zum nächsten Stammgast.", "Noch %lld Mittagessen bis zum nächsten Stammgast."),
        fr=("Encore %lld déjeuner avant le prochain habitué.", "Encore %lld déjeuners avant le prochain habitué."),
        es=("Falta %lld almuerzo para el próximo cliente fijo.", "Faltan %lld almuerzos para el próximo cliente fijo."),
        ja="次の常連さんまで、あとランチ %lld 回。", ko="다음 단골손님까지 점심 %lld번 남았어요.",
        en=("%lld more lunch until the next regular.", "%lld more lunches until the next regular.")),
    "Every regular has a seat. Otto is very proud.": dict(tr="Her müdavimin bir yeri var. Otto çok gururlu.", de="Jeder Stammgast hat seinen Platz. Otto ist sehr stolz.",
        fr="Chaque habitué a sa place. Otto est très fier.", es="Cada cliente fijo tiene su sitio. Otto está muy orgulloso.",
        ja="常連さん全員の席がそろいました。オットーはとても誇らしげ。", ko="단골손님 모두 자리가 생겼어요. 오토가 아주 뿌듯해해요."),
    "Same as yesterday, please. Exactly the same.": dict(tr="Dünkünün aynısı lütfen. Tıpatıp aynısı.", de="Wie gestern, bitte. Genau wie gestern.",
        fr="Comme hier, s'il te plaît. Exactement pareil.", es="Lo mismo que ayer, por favor. Exactamente igual.", ja="きのうと同じのを。まったく同じのをね。", ko="어제랑 같은 걸로요. 똑같이요."),
    "I count my peas. Every single one.": dict(tr="Bezelyelerimi sayarım. Tek tek.", de="Ich zähle meine Erbsen. Jede einzelne.",
        fr="Je compte mes petits pois. Un par un.", es="Cuento mis guisantes. Uno por uno.", ja="豆は数えるの。ひとつ残らずね。", ko="완두콩은 세어 먹어요. 하나도 빠짐없이."),
    "Big appetite, small plates. Don't ask.": dict(tr="İştah büyük, tabaklar küçük. Sorma.", de="Großer Hunger, kleine Teller. Frag nicht.",
        fr="Gros appétit, petites assiettes. Ne demande pas.", es="Mucho apetito, platos pequeños. No preguntes.", ja="食欲は大きく、お皿は小さく。聞かないで。", ko="식욕은 크게, 접시는 작게. 묻지 마요."),
    "I'll know it's right when it adds up.": dict(tr="Toplamı tutunca doğru olduğunu anlarım.", de="Wenn die Summe stimmt, weiß ich, dass es richtig ist.",
        fr="Je saurai que c'est juste quand le compte sera bon.", es="Sabré que está bien cuando cuadre la suma.", ja="合計が合えば、正解だってわかるの。", ko="합이 맞으면 맞는 거예요."),
    "Never two of the same thing. House rule.": dict(tr="Aynı şeyden asla iki tane yok. Ev kuralı.", de="Nie zweimal dasselbe. Hausregel.",
        fr="Jamais deux fois la même chose. Règle de la maison.", es="Nunca dos veces lo mismo. Norma de la casa.", ja="同じものは二つ頼まない。お店のルールだよ。", ko="같은 건 두 번 안 시켜요. 가게 규칙이죠."),
    "I take the window seat and do the sums in my head.": dict(tr="Cam kenarına oturur, toplamları kafamdan yaparım.", de="Ich nehme den Fensterplatz und rechne im Kopf.",
        fr="Je prends la place près de la fenêtre et je calcule de tête.", es="Me siento junto a la ventana y sumo de cabeza.", ja="窓ぎわの席で、頭の中で足し算するの。", ko="창가 자리에 앉아 머릿속으로 더해요."),
    "Seventeen in two? Eight and nine. Always.": dict(tr="İki tabakta on yedi mi? Sekiz ve dokuz. Her zaman.", de="Siebzehn in zwei? Acht und neun. Immer.",
        fr="Dix-sept en deux ? Huit et neuf. Toujours.", es="¿Diecisiete en dos? Ocho y nueve. Siempre.", ja="2皿で17？ 8と9。いつもそう。", ko="두 칸에 17? 8이랑 9. 언제나요."),
    "I came for the soup. I stay for the arithmetic.": dict(tr="Çorba için geldim. Hesap için kalıyorum.", de="Ich kam wegen der Suppe. Ich bleibe wegen der Rechnerei.",
        fr="Je suis venu pour la soupe. Je reste pour le calcul.", es="Vine por la sopa. Me quedo por las cuentas.", ja="スープ目当てで来て、計算が楽しくて居つきました。", ko="수프 먹으러 왔다가 계산이 좋아서 남았어요."),
    "One plate, one digit, no fuss.": dict(tr="Bir tabak, bir rakam, telaş yok.", de="Ein Teller, eine Ziffer, kein Theater.",
        fr="Une assiette, un chiffre, pas de chichis.", es="Un plato, un dígito, sin líos.", ja="一皿に数字ひとつ。それだけ。", ko="한 접시에 숫자 하나, 간단하게."),
    "Hard lunches are the best lunches.": dict(tr="En güzel servis zor olanıdır.", de="Schwere Mittagessen sind die besten.",
        fr="Les déjeuners difficiles sont les meilleurs.", es="Los almuerzos difíciles son los mejores.", ja="むずかしいランチこそ最高のランチ。", ko="어려운 점심이 제일 맛있어요."),
    "Otto, you remembered my order!": dict(tr="Otto, siparişimi hatırladın!", de="Otto, du hast meine Bestellung behalten!",
        fr="Otto, tu te souviens de ma commande !", es="¡Otto, te acordaste de mi pedido!", ja="オットー、わたしの注文おぼえててくれたの！", ko="오토, 내 주문 기억했네요!"),
    "Two hundred and fifty lunches. Who's counting? I am.": dict(tr="İki yüz elli servis. Kim sayıyor? Ben.", de="Zweihundertfünfzig Mittagessen. Wer zählt mit? Ich.",
        fr="Deux cent cinquante déjeuners. Qui compte ? Moi.", es="Doscientos cincuenta almuerzos. ¿Quién lleva la cuenta? Yo.",
        ja="ランチ250回。だれが数えてるって？ わたしだよ。", ko="점심 250번. 누가 세냐고요? 제가요."),

    # VoiceOver
    "Guest %lld is full": dict(tr="%lld isteyen misafir doydu", de="Gast %lld ist satt", fr="Le client %lld est rassasié", es="El cliente %lld está lleno", ja="%lld のお客さんがまんぷく", ko="%lld 손님이 배불러요"),
    "Row %lld, column %lld": dict(tr="Satır %1$lld, sütun %2$lld", de="Zeile %1$lld, Spalte %2$lld", fr="Ligne %1$lld, colonne %2$lld", es="Fila %1$lld, columna %2$lld",
                                  ja="%1$lld 行 %2$lld 列", ko="%1$lld행 %2$lld열"),
    "Note every digit that fits": dict(tr="Uyan tüm rakamları not al", de="Alle passenden Ziffern notieren", fr="Noter tous les chiffres possibles", es="Anotar todos los dígitos que encajan",
                                       ja="入る数字をすべてメモ", ko="들어갈 수 있는 숫자 모두 메모"),
    "wrong": dict(tr="yanlış", de="falsch", fr="faux", es="incorrecto", ja="まちがい", ko="틀림"),
    "Notes %@": dict(tr="Notlar %@", de="Notizen %@", fr="Notes %@", es="Notas %@", ja="メモ %@", ko="메모 %@"),
    "Empty": dict(tr="Boş", de="Leer", fr="Vide", es="Vacío", ja="空き", ko="비어 있음"),
    "Across, %lld in %lld": dict(tr="Yatay, %2$lld tabakta %1$lld", de="Waagrecht, %1$lld in %2$lld", fr="Horizontal, %1$lld en %2$lld", es="Horizontal, %1$lld en %2$lld",
                                 ja="よこ、%2$lld 皿で %1$lld", ko="가로, %2$lld칸에 %1$lld"),
    "Down, %lld in %lld": dict(tr="Dikey, %2$lld tabakta %1$lld", de="Senkrecht, %1$lld in %2$lld", fr="Vertical, %1$lld en %2$lld", es="Vertical, %1$lld en %2$lld",
                               ja="たて、%2$lld 皿で %1$lld", ko="세로, %2$lld칸에 %1$lld"),
    "full": dict(tr="doydu", de="satt", fr="rassasié", es="lleno", ja="まんぷく", ko="배부름"),
    "Doesn't fit": dict(tr="Uymuyor", de="Passt nicht", fr="Ne va pas", es="No encaja", ja="入らない", ko="안 들어감"),
}

# Lessons and daily orders, progression, ranking and store recovery.
S.update({
    "Archive": dict(
        tr="Arşiv",
        de="Archiv",
        fr="Archives",
        es="Archivo",
        ja="アーカイブ",
        ko="보관함"),
    "Retry order": dict(
        tr="Tekrar dene",
        de="Neuer Versuch",
        fr="Réessayer",
        es="Reintentar",
        ja="再挑戦",
        ko="다시 도전"),
    "%lld stars": dict(
        tr="%lld yıldız",
        de="%lld Sterne",
        fr="%lld étoiles",
        es="%lld estrellas",
        ja="星 %lld 個",
        ko="별 %lld개"),
    "Lemon Grove": dict(
        tr="Limon Bahçesi",
        de="Zitronenhain",
        fr="Citronneraie",
        es="Limonar",
        ja="レモンの森",
        ko="레몬 과수원"),
    "Pine Hill": dict(
        tr="Çam Tepesi",
        de="Kiefernhügel",
        fr="Colline des pins",
        es="Colina de los Pinos",
        ja="松の丘",
        ko="솔 언덕"),
    "Moon Market": dict(
        tr="Ay Pazarı",
        de="Mondmarkt",
        fr="Marché de la lune",
        es="Mercado Lunar",
        ja="月夜の市場",
        ko="달빛 시장"),
    "Finish without hints on these plates.": dict(
        tr="Bu tabaklarda ipucu kullanmadan bitir.",
        de="Löse diese Teller ohne Tipps.",
        fr="Termine sans utiliser d’indice sur ces assiettes.",
        es="Termina sin pistas en estos platos.",
        ja="この皿はヒントなしで解こう。",
        ko="이 접시들은 힌트 없이 완성하세요."),
    "All": dict(
        tr="Tümü",
        de="Alle",
        fr="Tout",
        es="Todos",
        ja="すべて",
        ko="전체"),
    "Missing stars": dict(
        tr="Eksik yıldızlar",
        de="Fehlende Sterne",
        fr="Étoiles manquantes",
        es="Estrellas pendientes",
        ja="未獲得の星",
        ko="남은 별"),
    "No missing stars": dict(
        tr="Tüm yıldızları topladın",
        de="Alle Sterne gesammelt",
        fr="Toutes les étoiles sont là",
        es="Tienes todas las estrellas",
        ja="星を全部集めたよ",
        ko="별을 모두 모았어요"),
    "Counter upgrade at %lld stars": dict(
        tr="Tezgâh %lld yıldızda gelişir",
        de="Ausbau bei %lld Sternen",
        fr="Amélioration à %lld étoiles",
        es="Mejora a las %lld estrellas",
        ja="星%lld個でお店を改装",
        ko="별 %lld개로 가게 업그레이드"),
    "Weekly guest": dict(
        tr="Haftanın konuğu",
        de="Wochengast",
        fr="Invité de la semaine",
        es="Invitado semanal",
        ja="今週のお客さん",
        ko="이번 주 손님"),
    "Badge earned!": dict(
        tr="Rozeti kazandın!",
        de="Abzeichen verdient!",
        fr="Badge obtenu !",
        es="¡Insignia conseguida!",
        ja="バッジ獲得！",
        ko="배지 획득!"),
    "Complete 3 orders by Sunday to earn a badge.": dict(
        tr="Pazar günü bitmeden 3 sipariş tamamla, rozet kazan.",
        de="Erfülle bis Sonntag 3 Bestellungen für ein Abzeichen.",
        fr="Termine 3 commandes avant la fin de dimanche pour gagner un badge.",
        es="Completa 3 pedidos antes de que termine el domingo para ganar una insignia.",
        ja="日曜までに注文を3件こなしてバッジを獲得しよう。",
        ko="일요일까지 주문 3개를 완료하고 배지를 받으세요."),
    "Order complete": dict(
        tr="Sipariş tamam",
        de="Bestellung fertig",
        fr="Commande terminée",
        es="Pedido listo",
        ja="注文完了",
        ko="주문 완료"),
    "Weekly badges": dict(
        tr="Haftalık rozetler",
        de="Wochenabzeichen",
        fr="Badges hebdomadaires",
        es="Insignias semanales",
        ja="週間バッジ",
        ko="주간 배지"),
    "Orders completed · %lld": dict(
        tr="Tamamlanan sipariş · %lld",
        de="Bestellungen erledigt · %lld",
        fr="Commandes terminées · %lld",
        es="Pedidos completados · %lld",
        ja="注文完了 · %lld",
        ko="주문 완료 · %lld"),
    "Make 8 across and 23 down. No repeats. Tap the only yellow digit.": dict(
        tr="Yatayda 8, dikeyde 23. Rakamları tekrarlama. Tek sarı tuşa dokun.",
        de="Waagerecht 8, senkrecht 23. Keine Wiederholungen. Tippe die gelbe Ziffer an.",
        fr="8 en ligne, 23 en colonne. Pas de doublon. Touche le chiffre jaune.",
        es="8 en horizontal y 23 en vertical. Sin repetir. Toca la cifra amarilla.",
        ja="横に8、縦に23。同じ数字は使えないよ。黄色い数字をタップしよう。",
        ko="가로 8, 세로 23. 같은 숫자는 한 번만 써요. 노란 숫자를 누르세요."),
    "The row needs 8. You served 6. How much is left?": dict(
        tr="Satırın toplamı 8 olmalı. 6’yı koydun. Kaç kaldı?",
        de="Die Reihe braucht 8. Du hast 6 serviert. Wie viel fehlt?",
        fr="Il faut 8 sur la ligne. Tu as servi 6. Combien manque-t-il ?",
        es="La fila suma 8. Ya serviste 6. ¿Cuánto falta?",
        ja="横の合計は8。6を出したね。あといくつ？",
        ko="가로 합은 8이에요. 6을 냈으니 얼마가 더 필요할까요?"),
    "Look below. Even 1+7+8+9 only makes 25. Which digit can reach 26?": dict(
        tr="Bir alta bak. 1+7+8+9 bile 25 ediyor. Hangi rakamla 26’ya ulaşırız?",
        de="Schau nach unten. Selbst 1+7+8+9 ergibt nur 25. Wie erreichst du 26?",
        fr="Regarde en bas. Même 1+7+8+9 ne fait que 25. Comment atteindre 26 ?",
        es="Mira abajo. Incluso 1+7+8+9 solo da 25. ¿Con qué cifra llegas a 26?",
        ja="下を見て。1+7+8+9でも25だね。どの数字なら26に届くかな？",
        ko="아래를 보세요. 1+7+8+9도 25예요. 어떤 숫자를 써야 26이 될까요?"),
    "Back up one plate. What completes 2 + ? + 3 = 6?": dict(
        tr="Bir tabak yukarı dön. 2 + ? + 3 = 6. Eksik rakam hangisi?",
        de="Einen Teller nach oben. Was fehlt bei 2 + ? + 3 = 6?",
        fr="Remonte d’une assiette. Que manque-t-il dans 2 + ? + 3 = 6 ?",
        es="Sube un plato. ¿Qué cifra falta en 2 + ? + 3 = 6?",
        ja="ひとつ上のお皿だよ。2 + ? + 3 = 6。何が入るかな？",
        ko="한 칸 위로 가요. 2 + ? + 3 = 6에서 빠진 숫자는 뭘까요?"),
    "4 takes 1+3. No 2+2 allowed. Which digit fits the column too?": dict(
        tr="4 için 1+3 gerekir. 2+2 olmaz. Hangisi sütuna da uyuyor?",
        de="4 geht mit 1+3. 2+2 ist verboten. Was passt auch in die Spalte?",
        fr="Pour 4, il faut 1+3. Pas de 2+2. Quel chiffre convient aussi à la colonne ?",
        es="Para 4 usa 1+3. No vale 2+2. ¿Qué cifra encaja también en la columna?",
        ja="4は1+3。2+2は使えないよ。縦にも合うのはどっち？",
        ko="4는 1+3이에요. 2+2는 안 돼요. 세로에도 맞는 숫자는 뭘까요?"),
    "17 takes 8+9. Down, 9+1+2+3 already exceeds 14. Which fits?": dict(
        tr="17 için 8+9 gerekir. Sütunda 9+1+2+3 bile 14’ü geçiyor. Hangisi uyar?",
        de="17 braucht 8+9. Senkrecht übersteigt schon 9+1+2+3 die 14. Was passt?",
        fr="17 exige 8+9. En colonne, 9+1+2+3 dépasse déjà 14. Quel chiffre convient ?",
        es="17 requiere 8+9. En la columna, 9+1+2+3 ya supera 14. ¿Cuál encaja?",
        ja="17は8+9。縦は9+1+2+3でも14を超えるよ。どっちが入るかな？",
        ko="17은 8+9예요. 세로는 9+1+2+3만 해도 14를 넘어요. 어느 쪽이 맞을까요?"),
    "Start at the edges. Which of 1 and 3 fits the row of 26?": dict(
        tr="Kenardan başla. Toplamı 26 olan satıra 1 mi uyar, 3 mü?",
        de="Beginne am Rand. Passt 1 oder 3 in die Reihe mit Summe 26?",
        fr="Commence au bord. Pour la ligne de 26, tu choisis 1 ou 3 ?",
        es="Empieza por el borde. ¿Encaja el 1 o el 3 en la fila de 26?",
        ja="端から始めよう。横の合計が26なら、1と3のどっちが入る？",
        ko="가장자리부터 시작해요. 가로 합이 26이면 1과 3 중 무엇이 맞을까요?"),
    "Check the edges for a single yellow digit.": dict(
        tr="Kenarlarda tek sarı tuşu kalan tabakları bul.",
        de="Suche am Rand nach Tellern mit nur einer gelben Ziffer.",
        fr="Cherche sur les bords une assiette avec un seul chiffre jaune.",
        es="Busca en los bordes un plato con una sola cifra amarilla.",
        ja="端で黄色い数字がひとつしかないお皿を探そう。",
        ko="가장자리에서 노란 숫자가 하나만 남은 접시를 찾아요."),
    "3 would need 7+8+9 above it to make 27. None can take 7. What remains?": dict(
        tr="Buraya 3 koyarsan 27 için üstte 7+8+9 gerekir. Hiçbirine 7 uymuyor. Ne kaldı?",
        de="Mit 3 bräuchtest du oben 7+8+9 für 27. Die 7 passt nirgends. Was bleibt?",
        fr="Avec 3, il faudrait 7+8+9 au-dessus pour faire 27. Pas de place pour 7. Que reste-t-il ?",
        es="Con 3 necesitarías 7+8+9 arriba para sumar 27. El 7 no cabe. ¿Qué queda?",
        ja="3を置くと27にするには上に7+8+9が必要。でも7は入らない。何が残る？",
        ko="3을 넣으면 27을 만들려면 위에 7+8+9가 필요해요. 7은 둘 곳이 없어요. 무엇이 남나요?"),
    "Hint, locked": dict(
        tr="İpucuyla dolduruldu, kilitli",
        de="Hinweis, gesperrt",
        fr="Indice, verrouillé",
        es="Pista, bloqueado",
        ja="ヒントで確定、変更不可",
        ko="힌트로 채운 칸, 잠김"),
    "Across (%@), down (%@). Only %lld fits both.": dict(
        tr="Yatay (%1$@), dikey (%2$@). Ortak tek rakam %3$lld.",
        de="Waagerecht (%1$@), senkrecht (%2$@). Nur %3$lld passt in beide.",
        fr="Ligne (%1$@), colonne (%2$@). Seul %3$lld convient aux deux.",
        es="Fila (%1$@), columna (%2$@). Solo el %3$lld encaja en ambas.",
        ja="横（%1$@）と縦（%2$@）の両方に合うのは%3$lldだけ。",
        ko="가로 (%1$@), 세로 (%2$@). 둘 다 맞는 숫자는 %3$lld뿐이에요."),
    "Another plate in %lld needs %lld. That leaves %lld here.": dict(
        tr="%1$lld için başka bir tabağa %2$lld gerekiyor. Buraya %3$lld kalıyor.",
        de="Bei %1$lld braucht ein anderer Teller die %2$lld. Hier bleibt %3$lld.",
        fr="Pour %1$lld, une autre assiette exige %2$lld. Il reste %3$lld ici.",
        es="Para %1$lld, otro plato requiere %2$lld. Aquí queda %3$lld.",
        ja="合計%1$lldにするには別のお皿に%2$lldが必要。ここは%3$lldだよ。",
        ko="합계 %1$lld에서 다른 접시에 %2$lld가 필요해요. 여기엔 %3$lld가 남아요."),
    "For %lld, %lld needs %lld. No other plate can take it. That leaves %lld.": dict(
        tr="%1$lld için %2$lld koyarsan %3$lld de gerekir. Diğer tabaklara uymuyor. Geriye %4$lld kalıyor.",
        de="Für %1$lld braucht %2$lld auch %3$lld. Kein anderer Teller passt. Es bleibt %4$lld.",
        fr="Pour %1$lld, avec %2$lld il faudrait %3$lld. Aucune autre assiette ne convient. Reste %4$lld.",
        es="Para %1$lld, con %2$lld haría falta %3$lld. No cabe en otro plato. Queda %4$lld.",
        ja="合計%1$lldで%2$lldを使うと%3$lldも必要。他の皿には置けないから%4$lldだよ。",
        ko="합계 %1$lld에 %2$lld를 쓰면 %3$lld도 필요해요. 다른 접시에 안 맞으니 %4$lld만 남아요."),
    "Regular’s order": dict(
        tr="Müdavim siparişi",
        de="Stammgastbestellung",
        fr="Commande d’un habitué",
        es="Pedido de un cliente habitual",
        ja="常連さんの注文",
        ko="단골 주문"),
    "Retry loading prices": dict(
        tr="Fiyatları yeniden yükle",
        de="Preise neu laden",
        fr="Recharger les prix",
        es="Volver a cargar precios",
        ja="価格を再読み込み",
        ko="가격 다시 불러오기"),
    "Daily video limit reached. Try tomorrow.": dict(
        tr="Günlük video hakkın bitti. Yarın tekrar dene.",
        de="Tageslimit für Videos erreicht. Versuch es morgen erneut.",
        fr="Limite de vidéos atteinte. Réessaie demain.",
        es="Has alcanzado el límite de vídeos. Vuelve mañana.",
        ja="本日の動画視聴上限に達しました。また明日どうぞ。",
        ko="오늘의 동영상 시청 한도에 도달했어요. 내일 다시 시도하세요."),
    "No video available. Retry": dict(
        tr="Video hazır değil. Tekrar dene",
        de="Kein Video verfügbar. Erneut versuchen",
        fr="Vidéo indisponible. Réessayer",
        es="No hay vídeo disponible. Reintentar",
        ja="動画がありません。再試行",
        ko="동영상이 없어요. 다시 시도"),
    "Restore ad removal": dict(
        tr="Reklam kaldırma hakkını geri yükle",
        de="Werbefreiheit wiederherstellen",
        fr="Rétablir la suppression des pubs",
        es="Restaurar la eliminación de anuncios",
        ja="広告非表示の購入を復元",
        ko="광고 제거 구매 복원"),
    "Ads between puzzles are off.": dict(
        tr="Bölüm arası reklamlar kapalı.",
        de="Werbung zwischen Rätseln ist deaktiviert.",
        fr="Les pubs entre les grilles sont désactivées.",
        es="Se han desactivado los anuncios entre puzles.",
        ja="パズル間の広告はオフです。",
        ko="퍼즐 사이의 광고가 꺼졌어요."),
    "No ad removal purchase found for this Apple ID.": dict(
        tr="Bu Apple kimliğinde reklam kaldırma satın alımı bulunamadı.",
        de="Für diese Apple-ID wurde kein Kauf zum Entfernen der Werbung gefunden.",
        fr="Aucun achat de suppression des pubs trouvé pour cet identifiant Apple.",
        es="No se ha encontrado una compra para quitar anuncios con este ID de Apple.",
        ja="このApple IDでは広告非表示の購入が見つかりませんでした。",
        ko="이 Apple ID로 구매한 광고 제거 내역이 없어요."),
    "Purchase could not be verified. Check your App Store history.": dict(
        tr="Satın alma doğrulanamadı. App Store satın alma geçmişini kontrol et.",
        de="Der Kauf konnte nicht bestätigt werden. Prüfe deine Käufe im App Store.",
        fr="Achat non vérifié. Consulte ton historique d’achats dans l’App Store.",
        es="No se pudo verificar la compra. Revisa tu historial de compras en el App Store.",
        ja="購入を確認できませんでした。App Storeの購入履歴を確認してください。",
        ko="구매를 확인할 수 없어요. App Store 구입 내역을 확인하세요."),
    "Waiting for purchase approval.": dict(
        tr="Satın alma onayı bekleniyor.",
        de="Kauf wartet auf Genehmigung.",
        fr="Achat en attente d’approbation.",
        es="Compra pendiente de aprobación.",
        ja="購入の承認待ちです。",
        ko="구매 승인을 기다리고 있어요."),
    "Purchase failed. Check your connection and try again.": dict(
        tr="Satın alma başarısız oldu. Bağlantını kontrol edip tekrar dene.",
        de="Kauf fehlgeschlagen. Prüfe deine Verbindung und versuche es erneut.",
        fr="Échec de l’achat. Vérifie ta connexion et réessaie.",
        es="Error en la compra. Comprueba tu conexión y vuelve a intentarlo.",
        ja="購入できませんでした。接続を確認してもう一度お試しください。",
        ko="구매에 실패했어요. 연결을 확인하고 다시 시도하세요."),
    "Could not restore purchases. Check your connection and try again.": dict(
        tr="Satın alımlar geri yüklenemedi. Bağlantını kontrol edip tekrar dene.",
        de="Käufe konnten nicht wiederhergestellt werden. Prüfe deine Verbindung und versuche es erneut.",
        fr="Restauration impossible. Vérifie ta connexion et réessaie.",
        es="No se han podido restaurar las compras. Comprueba tu conexión y vuelve a intentarlo.",
        ja="購入を復元できませんでした。接続を確認してもう一度お試しください。",
        ko="구매를 복원할 수 없어요. 연결을 확인하고 다시 시도하세요."),
    "Try again without hints on the starred plates.": dict(
        tr="Yıldızlı tabaklarda ipucu kullanmadan tekrar dene.",
        de="Versuch es auf den Sterntellern noch einmal ohne Hinweise.",
        fr="Réessaie sans indice sur les assiettes étoilées.",
        es="Vuelve a intentarlo sin pistas en los platos con estrella.",
        ja="星印のお皿でヒントを使わずにもう一度挑戦しよう。",
        ko="별이 있는 접시에서 힌트 없이 다시 도전하세요."),
    "no match": dict(
        tr="uygun rakam yok",
        de="passt nicht",
        fr="aucune possibilité",
        es="sin opciones",
        ja="候補なし",
        ko="후보 없음"),
    "Counter upgraded!": dict(
        tr="Tezgâhın gelişti!",
        de="Theke verbessert!",
        fr="Comptoir amélioré !",
        es="¡Mostrador mejorado!",
        ja="カウンターが進化！",
        ko="카운터 업그레이드!"),
    "Ranked time %@ · +%llds": dict(
        tr="Sıralama süresi %1$@ · +%2$lld sn",
        de="Ranglistenzeit %1$@ · +%2$lld s",
        fr="Temps classé %1$@ · +%2$lld s",
        es="Tiempo en la clasificación %1$@ · +%2$lld s",
        ja="ランキングタイム %1$@ · +%2$lld秒",
        ko="순위 기록 %1$@ · +%2$lld초"),
    "A new daily has started. This time won’t be ranked.": dict(
        tr="Yeni günlük bulmaca başladı. Bu süre sıralamaya girmeyecek.",
        de="Ein neues Tagesrätsel hat begonnen. Diese Zeit wird nicht gewertet.",
        fr="Un nouveau défi a commencé. Ce temps ne sera pas classé.",
        es="Ya empezó el reto del día. Este tiempo no entrará en la clasificación.",
        ja="新しい日替わりパズルが始まったため、このタイムはランキング対象外です。",
        ko="새 일일 퍼즐이 시작되어 이 기록은 순위에 반영되지 않아요."),
    "%@ · Keepsake earned": dict(
        tr="%@ · Hatıra kazandın",
        de="%@ · Andenken erhalten",
        fr="%@ · Souvenir obtenu",
        es="%@ · Recuerdo conseguido",
        ja="%@ · 記念品を獲得",
        ko="%@ · 기념품 획득"),
    "Weekly badge · %@": dict(
        tr="Haftanın rozeti · %@",
        de="Wochenabzeichen · %@",
        fr="Badge de la semaine · %@",
        es="Insignia semanal · %@",
        ja="週間バッジ · %@",
        ko="주간 배지 · %@"),
    "You can’t repeat %lld. Try %@.": dict(
        tr="%1$lld iki kez kullanılamaz. %2$@ dene.",
        de="Die %1$lld darf nicht doppelt vorkommen. Versuch %2$@.",
        fr="Pas deux fois le %1$lld. Essaie %2$@.",
        es="No puedes repetir el %1$lld. Prueba con %2$@.",
        ja="%1$lldは重複できないよ。%2$@を試そう。",
        ko="%1$lld은 중복할 수 없어요. %2$@을 시도해 보세요."),
    "You can’t use %lld twice in %lld.": dict(
        tr="%2$lld toplamında %1$lld iki kez kullanılamaz.",
        de="Bei %2$lld darf die %1$lld nur einmal vorkommen.",
        fr="Pour faire %2$lld, tu ne peux pas utiliser deux fois le %1$lld.",
        es="No puedes usar %1$lld dos veces para sumar %2$lld.",
        ja="合計%2$lldでは%1$lldを2回使えないよ。",
        ko="합계 %2$lld에 %1$lld을 두 번 쓸 수 없어요."),
    "Check the highlighted digit against both totals.": dict(
        tr="Seçili rakamı iki toplam için de kontrol et.",
        de="Prüfe die markierte Zahl mit beiden Summen.",
        fr="Vérifie le chiffre sélectionné avec les deux sommes.",
        es="Comprueba el dígito marcado con ambas sumas.",
        ja="選んだ数字を両方の合計で確認しよう。",
        ko="선택한 숫자가 두 합계에 맞는지 확인하세요."),
    "Check which digits the other plates still need.": dict(
        tr="Diğer tabaklara hangi rakamlar gerekiyor?",
        de="Welche Ziffern brauchen die übrigen Teller?",
        fr="Quels chiffres manquent aux autres assiettes ?",
        es="¿Qué dígitos necesitan los demás platos?",
        ja="ほかのお皿に必要な数字は何かな？",
        ko="다른 접시에 어떤 숫자가 필요한지 확인하세요."),
    "Across (%@), down (%@). Which digit fits both?": dict(
        tr="Yatay (%1$@), dikey (%2$@). Hangi rakam ortak?",
        de="Waagerecht (%1$@), senkrecht (%2$@). Welche Ziffer passt zu beiden?",
        fr="Ligne (%1$@), colonne (%2$@). Quel chiffre est commun ?",
        es="Fila (%1$@), columna (%2$@). ¿Qué dígito encaja en ambas?",
        ja="横（%1$@）、縦（%2$@）。両方に入る数字は？",
        ko="가로(%1$@), 세로(%2$@). 둘 다 가능한 숫자는?"),
    "Another plate in %lld needs %lld. What remains?": dict(
        tr="%1$lld toplamında başka bir tabağa %2$lld gerekiyor. Ne kalıyor?",
        de="Bei %1$lld braucht ein anderer Teller die %2$lld. Was bleibt?",
        fr="Pour %1$lld, une autre assiette exige le %2$lld. Que reste-t-il ?",
        es="Para sumar %1$lld, otro plato necesita %2$lld. ¿Qué queda?",
        ja="合計%1$lldでは別のお皿に%2$lldが必要だよ。何が残る？",
        ko="합계 %1$lld에서 다른 접시에 %2$lld이 필요해요. 무엇이 남나요?"),
    "For %lld, %lld needs %lld. No other plate can take it.": dict(
        tr="%1$lld için %2$lld koyarsan %3$lld de gerekir. Başka hiçbir tabağa uymuyor.",
        de="Bei %1$lld erfordert die %2$lld eine %3$lld. Dafür ist kein anderer Teller frei.",
        fr="Pour %1$lld, le %2$lld exige le %3$lld. Aucune autre assiette ne peut le prendre.",
        es="Para %1$lld, el %2$lld exige un %3$lld. No cabe en ningún otro plato.",
        ja="合計%1$lldでは%2$lldに%3$lldが必要。でもほかのお皿に置けないよ。",
        ko="합계 %1$lld에서 %2$lld을 넣으려면 %3$lld이 필요한데 다른 접시에 놓을 수 없어요."),
    "Place digit · −1 hint": dict(
        tr="Yerleştir · −1 ipucu",
        de="Einsetzen · −1 Tipp",
        fr="Placer · −1 indice",
        es="Colocar · −1 pista",
        ja="数字を入れる · ヒント−1",
        ko="숫자 넣기 · 힌트 −1"),
    "Place digit · −1 hint · +30s": dict(
        tr="Yerleştir · −1 ipucu · +30 sn",
        de="Einsetzen · −1 Tipp · +30 s",
        fr="Placer · −1 indice · +30 s",
        es="Colocar · −1 pista · +30 s",
        ja="数字を入れる · ヒント−1 · +30秒",
        ko="숫자 넣기 · 힌트 −1 · +30초"),
    "I’ll try it": dict(
        tr="Kendim deneyeyim",
        de="Selbst versuchen",
        fr="J’essaie sans aide",
        es="Voy a intentarlo",
        ja="自分で試す",
        ko="직접 해 볼게요"),
    "Placing this digit with a hint will cost you today’s order on this attempt.": dict(
        tr="Bu tabağa ipucuyla rakam yerleştirirsen bu denemede siparişi kazanamazsın.",
        de="Mit einem Tipp auf diesem Teller verlierst du den heutigen Auftrag für diesen Versuch.",
        fr="Utiliser un indice ici fait perdre la commande du jour pour cet essai.",
        es="Usar una pista aquí te hará perder el pedido de hoy en este intento.",
        ja="ここでヒントを使うと今回の挑戦では注文を達成できません。",
        ko="여기서 힌트를 쓰면 이번 도전에서는 오늘의 주문을 달성할 수 없어요."),
})

TRACKING = dict(
    en="This lets ads suit you better. If you say no, you still get ads, just less personal ones, and every puzzle stays free.",
    tr="Bu, reklamların sana daha uygun olmasını sağlar. İzin vermezsen reklamlar yine gösterilir, yalnızca daha az kişiseldir; bütün bulmacalar ücretsiz kalır.",
    de="Damit passt die Werbung besser zu dir. Wenn du ablehnst, siehst du trotzdem Werbung, nur weniger persönliche, und alle Rätsel bleiben kostenlos.",
    fr="Cela rend les pubs plus adaptées. Si vous refusez, vous verrez toujours des pubs, simplement moins personnalisées, et tous les puzzles restent gratuits.",
    es="Así los anuncios se ajustan mejor a ti. Si dices que no, seguirás viendo anuncios, solo que menos personalizados, y todos los puzles seguirán siendo gratis.",
    ja="広告をあなたに合ったものにするために使います。許可しなくても広告は表示されますが、あまり個人に合わせたものではなくなります。パズルはすべて無料のままです。",
    ko="광고를 더 잘 맞추는 데 사용해요. 거부해도 광고는 나오지만 덜 개인화되고, 모든 퍼즐은 계속 무료예요.",
)


def unit(text):
    return {"stringUnit": {"state": "translated", "value": text}}


def entry(value):
    if isinstance(value, tuple):
        one, other = value
        return {"variations": {"plural": {"one": unit(one), "other": unit(other)}}}
    return unit(value)


def main():
    root = os.path.join(os.path.dirname(__file__), "..", "Kakuro")
    strings = {}
    for key in sorted(S):
        langs = S[key]
        missing = [lang for lang in LANGS if lang not in langs]
        assert not missing, (key, missing)
        locs = {lang: entry(langs[lang]) for lang in LANGS}
        if "en" in langs:
            locs["en"] = entry(langs["en"])
        strings[key] = {"localizations": locs}
    with open(os.path.join(root, "Localizable.xcstrings"), "w", encoding="utf-8") as f:
        json.dump({"sourceLanguage": "en", "strings": strings, "version": "1.0"}, f, ensure_ascii=False, indent=2)
    info = {"NSUserTrackingUsageDescription": {"extractionState": "manual",
            "localizations": {lang: unit(TRACKING[lang]) for lang in ["en"] + LANGS}}}
    with open(os.path.join(root, "InfoPlist.xcstrings"), "w", encoding="utf-8") as f:
        json.dump({"sourceLanguage": "en", "strings": info, "version": "1.0"}, f, ensure_ascii=False, indent=2)
    print(len(strings), "strings,", len(LANGS), "languages")


if __name__ == "__main__":
    main()
