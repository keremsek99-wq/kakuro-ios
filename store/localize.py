"""Store texts per language. Run: python store/localize.py -> checks limits, writes store/STORE_TEXTS.md"""
import os, sys

LIMITS = {"name": 30, "subtitle": 30, "keywords": 100, "promo": 170, "description": 4000}

TEXTS = {
"tr": dict(name="Otto's Counter: Kakuro Bulmaca", subtitle="Rahatlatıcı sayı oyunu",
keywords="sudoku,mantık,zeka,matematik,toplama,rakam,günlük,beyin,sakin,işlem,çapraz,toplam,su samuru,kafa",
promo="Her gün yeni bir günün menüsü. Misafirleri doyur, serini koru.",
description="""Otto, Liman Sokağı'nda küçücük bir öğle yemeği tezgâhı işletiyor. Misafirleri de sayılar konusunda çok titiz.

Otto's Counter, çapraz toplam bulmacası Kakuro'nun sıcacık hâli. Her misafir tam bir toplam ister. Tabakları 1'den 9'a kadar rakamlarla doldur, herkes tam istediğini alsın. Aynı misafire aynı rakamı iki kez verme.

NEDEN BİR TABAK DAHA İSTEYECEKSİN
• 4×4 ısınmalardan kalabalık 8×8 tezgâhlara 600 servis
• Her servisin tek bir çözümü var ve yalnızca mantıkla çözülür. Tahmin yok.
• Her gün yeni bir günün menüsü, günlük seri ve Game Center sıralaması
• Takıldın mı? Otto rakamı yazıp geçmez, neden oraya gelmesi gerektiğini anlatır
• Notlar, geri alma ve basılı tutunca uyan tüm rakamları not eden kısayol
• Yıldız topladıkça güzelleşen bir tezgâh
• Oynadıkça tezgâha katılan on iki müdavim
• Hafif titreşimler, isteğe bağlı sesler ve VoiceOver desteği

KEYFİNE GÖRE OYNA
Oynaması ücretsiz. Tek seferlik satın alma, bulmacalar arasındaki reklamları kaldırır. Ek ipucu için izlenen isteğe bağlı videolar kalır. İstersen 20'lik veya 60'lık ipucu paketi de alabilirsin."""),

"de-DE": dict(name="Otto's Counter: Kakuro Rätsel", subtitle="Gemütliche Zahlenrätsel",
keywords="sudoku,logik,mathe,rechnen,summen,kreuzsummen,denkspiel,knobeln,gehirn,täglich,otter,ruhig,ziffern",
promo="Jeden Tag ein neues Tagesgericht. Mach die Gäste satt und halte deine Serie.",
description="""Otto führt eine winzige Mittagstheke in der Hafenstraße, und seine Gäste nehmen es mit Zahlen sehr genau.

Otto's Counter ist Kakuro, das Kreuzsummenrätsel, gemütlich serviert. Jeder Gast möchte eine genaue Summe. Fülle die Teller mit den Ziffern 1 bis 9, damit jeder exakt bekommt, was er bestellt hat, und serviere keinem Gast dieselbe Ziffer zweimal.

WARUM DU NACHSCHLAG WILLST
• 600 Mittagsrunden, von 4×4 zum Aufwärmen bis zur vollen 8×8-Theke
• Jedes Rätsel hat genau eine Lösung und ist allein mit Logik lösbar. Kein Raten.
• Jeden Tag ein neues Tagesgericht, mit Serie und Game-Center-Bestenliste
• Du hängst fest? Otto erklärt, warum eine Ziffer genau dorthin gehört, statt sie nur einzutragen
• Notizen, Rückgängig und langes Drücken, um alle noch passenden Ziffern zu notieren
• Eine Theke, die mit deinen gesammelten Sternen immer schöner wird
• Zwölf Stammgäste, die nach und nach dazukommen
• Sanfte Haptik, optionale Töne und VoiceOver-Unterstützung

SPIEL, WIE DU MAGST
Kostenlos spielbar. Ein einmaliger Kauf entfernt die Werbung zwischen den Rätseln. Freiwillige Videos für zusätzliche Tipps bleiben verfügbar. Außerdem gibt es Pakete mit 20 oder 60 Tipps."""),

"fr-FR": dict(name="Otto's Counter: Kakuro", subtitle="Jeu de chiffres tout doux",
keywords="sudoku,logique,maths,calcul,sommes,croisées,puzzle,casse-tête,cerveau,quotidien,loutre,calme,nombres",
promo="Un nouveau plat du jour chaque jour. Régalez les clients et gardez votre série.",
description="""Otto tient un tout petit comptoir rue du Port, et ses clients sont très pointilleux sur les chiffres.

Otto's Counter, c'est le Kakuro, le jeu des sommes croisées, en version chaleureuse. Chaque client veut un total exact. Remplissez les assiettes avec les chiffres de 1 à 9 pour servir à chacun précisément sa commande, sans jamais lui donner deux fois le même chiffre.

POURQUOI VOUS EN REPRENDREZ
• 600 déjeuners, des échauffements 4×4 aux grands comptoirs 8×8
• Une seule solution par grille, toujours accessible par la logique. Jamais au hasard.
• Un nouveau plat du jour chaque jour, avec une série et un classement Game Center
• Bloqué ? Otto explique pourquoi un chiffre va à cet endroit, au lieu de simplement le poser
• Notes, annulation et appui long pour noter tous les chiffres encore possibles
• Un comptoir qui s'embellit grâce à vos étoiles
• Douze habitués qui arrivent au fil des parties
• Vibrations légères, sons facultatifs et prise en charge de VoiceOver

JOUEZ À VOTRE FAÇON
Jeu gratuit. Un achat unique supprime les pubs entre les grilles. Les vidéos facultatives pour obtenir des indices restent disponibles. Vous pouvez aussi acheter des packs de 20 ou 60 indices."""),

"es-ES": dict(name="Otto's Counter: Kakuro", subtitle="Puzles de números con calma",
keywords="sudoku,lógica,mates,sumas,cruzadas,cálculo,mente,cerebro,diario,rompecabezas,nutria,relax,pasatiempo",
promo="Un nuevo plato del día cada día. Da de comer a los clientes y mantén tu racha.",
description="""Otto lleva un pequeño mostrador de comidas en la calle del Puerto, y sus clientes son muy exigentes con los números.

Otto's Counter es Kakuro, el puzle de sumas cruzadas, en su versión más acogedora. Cada cliente quiere un total exacto. Llena los platos con los dígitos del 1 al 9 para servir a cada uno justo lo que ha pedido, sin repetirle nunca el mismo dígito.

POR QUÉ QUERRÁS REPETIR
• 600 almuerzos, desde calentamientos de 4×4 hasta mostradores llenos de 8×8
• Cada puzle tiene una única solución y se resuelve solo con lógica. Sin adivinar.
• Un nuevo plato del día cada día, con racha y clasificación de Game Center
• ¿Te atascas? Otto te explica por qué un dígito va ahí, en vez de limitarse a ponerlo
• Notas, deshacer y pulsación larga para anotar todos los dígitos que aún encajan
• Un mostrador que mejora con las estrellas que ganas
• Doce clientes fijos que se van sumando mientras juegas
• Vibración suave, sonidos opcionales y compatibilidad con VoiceOver

JUEGA A TU MANERA
Jugar es gratis. Una compra única quita los anuncios entre puzles. Los vídeos opcionales para conseguir pistas siguen disponibles. También puedes comprar paquetes de 20 o 60 pistas."""),

"ja": dict(name="Otto's Counter: カックロ", subtitle="足し算でとく、ほっこり数字パズル",
keywords="ナンプレ,加算クロス,足し算クロス,脳トレ,計算,論理,ロジック,頭の体操,暇つぶし,毎日,カワウソ,癒し,かわいい,算数,クロスワード,無料,ひとり,ゲーム",
promo="「本日のおすすめ」は毎日更新。お客さんをまんぷくにして、連続記録をのばそう。",
description="""港通りで小さなランチのお店をひらくカワウソのオットー。お客さんはみんな、数字にとてもこだわります。

Otto's Counterは、足し算パズル「カックロ」をほっこり楽しめるゲームです。お客さんの注文は、ぴったりの合計。1から9の数字をお皿に入れて、注文どおりにそろえましょう。同じお客さんに同じ数字は2回出せません。

おかわりしたくなる理由
• 4×4のウォームアップから、にぎやかな8×8まで600問
• 答えは必ずひとつ。論理だけで解けるので、当てずっぽうは不要
• 毎日新しい「本日のおすすめ」。連続記録とGame Centerランキングに対応
• 困ったときは、オットーがその数字になる理由を説明
• メモ、取り消し、長押しで入る数字をまとめてメモ
• 集めたスターで、お店がどんどんすてきに
• 遊ぶほど増える12人の常連さん
• やさしい振動、オフにできる効果音、VoiceOver対応

あそび方は自由
無料で遊べます。一度の購入で、パズルの合間の広告を消せます。ヒントがもらえる動画広告は、見たいときだけ引き続き利用できます。ヒント20個・60個のパックもあります。"""),

"ko": dict(name="Otto's Counter: 가쿠로", subtitle="포근한 숫자 퍼즐",
keywords="카쿠로,스도쿠,덧셈,논리,두뇌,수학,로직,계산,크로스,합,매일,수달,힐링,귀여운,혼자,게임,무료,머리,트레이닝,집중력,킬링타임",
promo="매일 새로운 오늘의 메뉴. 손님을 배불리 먹이고 연속 기록을 이어 가세요.",
description="""수달 오토는 항구 거리에서 작은 점심 가게를 합니다. 손님들은 숫자에 아주 까다롭죠.

Otto's Counter는 덧셈 퍼즐 가쿠로를 포근하게 즐기는 게임입니다. 손님마다 원하는 합계가 정해져 있어요. 접시에 1부터 9까지의 숫자를 채워 주문에 딱 맞춰 주세요. 한 손님에게 같은 숫자를 두 번 줄 수는 없습니다.

한 그릇 더 찾게 되는 이유
• 4×4 워밍업부터 북적이는 8×8까지 600개의 퍼즐
• 정답은 언제나 하나. 논리만으로 풀 수 있어 찍을 필요가 없습니다
• 매일 새로운 오늘의 메뉴, 연속 기록과 Game Center 순위표
• 막히면 오토가 왜 그 숫자여야 하는지 설명해 줍니다
• 메모, 실행 취소, 길게 눌러 가능한 숫자를 한 번에 메모
• 모은 별로 점점 멋있어지는 가게
• 플레이할수록 찾아오는 단골손님 12명
• 부드러운 진동, 끌 수 있는 효과음, VoiceOver 지원

내 방식대로 즐기기
무료로 플레이할 수 있습니다. 한 번 구매하면 퍼즐 사이의 광고가 사라집니다. 힌트를 받는 선택형 동영상 광고는 계속 이용할 수 있습니다. 힌트 20개, 60개 묶음도 구매할 수 있습니다."""),
}


def problems():
    out = []
    for lang, t in TEXTS.items():
        for field, limit in LIMITS.items():
            if len(t[field]) > limit:
                out.append(f"{lang} {field}: {len(t[field])}/{limit}")
        words = t["keywords"].split(",")
        if len(set(words)) != len(words) or any(w != w.strip() or not w for w in words):
            out.append(f"{lang} keywords: duplicate or spaced entry")
        shown = (t["name"] + " " + t["subtitle"]).lower().replace(":", " ").replace(",", " ").split()
        out += [f"{lang} keyword already in name/subtitle: {w}" for w in words if w.lower() in shown]
    return out


if __name__ == "__main__":
    bad = problems()
    print("\n".join(bad) or "limits ok")
    for l, t in TEXTS.items():
        print(l, {k: f"{len(t[k])}/{v}" for k, v in LIMITS.items()})
    md = ["# Otto's Counter: App Store texts (draft)\n"]
    for l, t in TEXTS.items():
        md.append(f"## {l}\n\n**Name:** {t['name']}\n\n**Subtitle:** {t['subtitle']}\n\n**Keywords:** {t['keywords']}\n\n**Promotional text:** {t['promo']}\n\n{t['description']}\n")
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "STORE_TEXTS.md"), "w").write("\n".join(md))
    sys.exit(bool(bad))
