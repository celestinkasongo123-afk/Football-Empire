"""Which part of a name the commentator says, and how it sounds.

spoken() must match Names.key in game/commentary.gd.
"""
import re, unicodedata
import speech as K

PART = set("de da do dos das di del della dal dalla degli delle dello van der den von zu zum vom ter ten te la le lo el al bin ben mac mc st. saint san santa abu abou ould vander ait aït op of af".split())
TAIL = set("júnior junior jr jr. neto filho sobrinho ii iii segundo".split())


def spoken(name):
    w = name.replace("’", "'").split()
    if not w: return ""
    while len(w) > 1 and w[-1].lower() in TAIL: w.pop()
    last = w[-1]
    # Korean names keep the family name first.
    if len(w) == 2 and "-" in last and last.split("-")[-1][:1].islower() and len(w[0]) <= 5: return w[0].lower()
    i = len(w) - 1
    while i > 1 and w[i - 1].lower() in PART: i -= 1
    return " ".join(w[i:]).lower()


LANG = {}
for code, places in {
    "es": "Spain", "es-419": "Argentina,Mexico,Colombia,Uruguay,Chile,Paraguay,Peru,Ecuador,Venezuela,Bolivia,Costa Rica,Honduras,Panama,Guatemala,El Salvador,Dominican Republic,Cuba,Equatorial Guinea",
    "pt": "Portugal,Angola,Cape Verde,Guinea-Bissau,Mozambique", "pt-br": "Brazil",
    "fr-fr": "France,Senegal,Côte d'Ivoire,Mali,Guinea,Burkina Faso,Cameroon,DR Congo,Congo,Gabon,Togo,Benin,Central African Republic,Madagascar,Haiti,Luxembourg,Niger,Comoros,Guadeloupe",
    "de": "Germany,Austria,Switzerland", "nl": "Netherlands,Belgium,Suriname,Curaçao", "it": "Italy", "pl": "Poland", "tr": "Turkey,Azerbaijan", "da": "Denmark,Faroe Islands", "sv": "Sweden", "nb": "Norway", "fi": "Finland", "cs": "Czech Republic", "sk": "Slovakia",
    "hr": "Croatia,Serbia,Bosnia and Herzegovina,Montenegro,North Macedonia,Slovenia,Kosovo", "sq": "Albania", "hu": "Hungary", "ro": "Romania,Moldova", "ja": "Japan"}.items():
    for place in places.split(","): LANG[place] = code

# Sounds English lacks become the nearest one a British commentator would use.
MAP = [("ɔø", "Y"), ("ɔʏ", "Y"), ("ɔɪ", "Y"), ("ɛɪ", "I"), ("aɪ", "I"), ("aʊ", "W"), ("ɑu", "W"), ("ʌu", "W"), ("œy", "W"), ("eɪ", "A"), ("eː", "A"),
       ("t͡s", "ts"), ("d͡z", "dz"), ("t͡ɕ", "ʧ"), ("d͡ʑ", "ʤ"), ("t͡ʃ", "ʧ"), ("d͡ʒ", "ʤ"), ("tʃ", "ʧ"), ("dʒ", "ʤ"), ("tɕ", "ʧ"), ("dʑ", "ʤ"),
       ("ɔ̃", "ɒn"), ("ɑ̃", "ɒn"), ("ɛ̃", "an"), ("œ̃", "ʌn"), ("ɐ̃", "an"), ("ã", "an"), ("õ", "ɒn"), ("ẽ", "ɛn"), ("ĩ", "iːn"), ("ũ", "uːn"),
       ("ʁ", "ɹ"), ("ʀ", "ɹ"), ("ɾ", "ɹ"), ("r̝", "ɹʒ"), ("r", "ɹ"), ("ɽ", "ɹ"), ("ɲ", "nj"), ("ʎ", "lj"), ("ʝ", "j"), ("ɟ", "j"), ("ɕ", "ʃ"), ("ʑ", "ʒ"), ("ʂ", "ʃ"), ("ʐ", "ʒ"), ("ç", "h"), ("x", "h"), ("χ", "h"), ("ħ", "h"), ("ʕ", ""), ("ʔ", ""), ("ɣ", "ɡ"), ("β", "b"), ("ɸ", "f"), ("ʋ", "v"), ("ɱ", "m"), ("ɫ", "l"), ("ɬ", "l"), ("c", "k"), ("q", "k"), ("ɥ", "w"), ("ð", "d"),
       ("ɨ", "ɪ"), ("ʉ", "uː"), ("ɯ", "ʊ"), ("yː", "uː"), ("y", "uː"), ("ʏ", "ʊ"), ("øː", "ɜː"), ("ø", "ɜː"), ("œː", "ɜː"), ("œ", "ɜː"), ("ɵ", "ʊ"), ("ɤ", "ʌ"), ("ɐ", "ə"), ("ʲ", "j"), ("ʰ", ""), ("ʷ", "w"), ("̃", "n"), ("ˑ", ""), ("͡", ""), ("̩", ""), ("̯", ""), ("̪", "")]
OPEN = {"es", "es-419", "it", "pt", "pt-br", "ja", "hr", "sq", "ro"}


def sounds(text, lang="en-gb"):
    text = text.title() if text.islower() else text
    if lang.startswith("en"): return K.g2p(text)
    p = unicodedata.normalize("NFD", K.phonemes(text, "it" if lang == "ja" else lang))
    if lang.startswith("pt"): p = p.replace("y", "i")
    for a, b in MAP: p = p.replace(unicodedata.normalize("NFD", a), b)
    p = re.sub(r"(.)\1+", r"\1", p)
    p = re.sub(r"n(?=ˈ?[bp])", "m", p)
    p = re.sub(r"ɜ(?!ː)", "ə", p.replace("Aŋ", "ɛn").replace("nŋ", "n").replace("njnj", "nj"))
    p = re.sub(r"[ŋ](?=ˈ?[tdsʃzlv])", "n", p)
    if lang.startswith("pt"):
        # Endings the way they are usually read out in English.
        p = re.sub(r"[ɪi]ʃ(?=$| )", "ɛz", p); p = re.sub(r"[ʊu]ː?[ʃs](?=$| )", "Qs", p); p = re.sub(r"[əa]ʃ(?=$| )", "əs", p); p = re.sub(r"ʊ(?=$| )", "Q", p)
    if lang.startswith("fr") and re.search(r"(é|ay|aye|ey)$", text): p = re.sub(r"ɛ$", "A", p)
    if lang.startswith("es"): p = re.sub(r"^([ˈˌ]?)b", r"\1v", p) if text[0] in "Vv" else p
    if lang in OPEN: p = re.sub(r"e(?=$|[ ,!.])", "A", p)
    p = re.sub(r"o(?=$|[ ,!.])", "Q", p)
    if lang in OPEN: p = re.sub(r"(?<!ˈ)a(?=$|[ ,!.])", "ə", p)
    p = re.sub(r"(?<=ˈ)e", "ɛ", p)
    p = re.sub(r"(?<=ˈ)o(?!ː)", "ɔː" if lang in OPEN else "ɒ", p)
    return "".join(c for c in p if c in K.VOCAB)


# Famous names where the spelling misleads, in the symbols the voice model uses.
SAID = {k: v for k, v in (row.split("=") for row in """mbappé=əmbˈæpA;haaland=hˈɑːlənd;kvaratskhelia=kvˌæɹətskˈAliə;gyökeres=jˈɜːkəɹɛʃ;ødegaard=ˈɜːdəɡɑːd;højlund=hˈYlʊnd;son=sˈɒn;szoboszlai=sˈɒbɒslI;osimhen=ˈɒsɪmən;salah=sˈælə;saka=sˈɑːkə;isak=ˈiːsæk;de bruyne=də bɹˈYnə;van dijk=van dˈIk;neuer=nˈYə;müller=mˈʊlə;kimmich=kˈɪmɪk;musiala=mˌuːziˈɑːlə;sané=sˈɑːnA;gündoğan=ɡˈʊndəwæn;çalhanoğlu=ʧˌælhənˈQluː;güler=ɡˈuːlə;yıldız=jˈɪldɪz;lewandowski=lˌɛvənˈdɒfski;szczęsny=ʧˈɛzni;oblak=ˈɒblæk;ter stegen=tɜː stˈAɡən;courtois=kˈɔːtwɑː;alisson=ˈælɪsən;ederson=ˈɛdəsən;casemiro=kˌæzəmˈiəɹQ;neymar=nˈAmɑː;messi=mˈɛsi;ronaldo=ɹənˈældQ;vinícius=vɪnˈiːʃəs;rodrygo=ɹɒdɹˈiːɡQ;raphinha=ɹəfˈiːnjə;militão=mˌɪlɪtˈW;endrick=ˈɛndɹɪk;estêvão=ˌɛstəvˈW;joão=ʒuˈW;félix=fˈAlɪks;dias=dˈiːəz;neves=nˈɛvəz;leão=liˈW;fernandes=fənˈændɛz;silva=sˈɪlvə;palhinha=pælˈiːnjə;gvardiol=ɡvˈɑːdiɒl;kovačić=kˈɒvəʧɪʧ;modrić=mˈɒdɹɪʧ;perišić=pˈɛɹɪsɪʧ;vlahović=vlˈæhəvɪʧ;šeško=ʃˈɛʃkQ;džeko=ʤˈɛkQ;griezmann=ɡɹˈiːzmən;dembélé=dˈɛmbəlA;tchouaméni=ʧˌuːəmˈAni;camavinga=kˌæməvˈɪŋɡə;koundé=kuːndˈA;konaté=kˈɒnətA;saliba=səlˈiːbə;upamecano=uːpˌæməkˈɑːnQ;maignan=mˈInjɒn;barcola=bɑːkˈQlə;doué=duˈA;olise=ɒlˈiːs;cherki=ʃˈɛəki;kanté=kɒntˈA;donnarumma=dˌɒnəɹˈuːmə;bastoni=bæstˈQni;barella=bəɹˈɛlə;chiesa=kiˈAzə;yamal=jæmˈæl;pedri=pˈɛdɹi;gavi=ɡˈævi;cubarsí=kˌuːbɑːsˈiː;olmo=ˈɒlmQ;rodri=ɹˈɒdɹi;carvajal=kˌɑːvəhˈæl;williams=wˈɪljəmz;mac allister=məkˈælɪstə;álvarez=ˈælvəɹɛz;martínez=mɑːtˈiːnɛz;di maría=di məɹˈiːə;romero=ɹəmˈɛəɹQ;fernández=fənˈændɛz;núñez=nˈuːnjɛz;valverde=vælvˈɛədA;araújo=əɹˈWhQ;díaz=dˈiːæz;rodríguez=ɹɒdɹˈiːɡɛz;caicedo=kIsˈAdQ;hakimi=hækˈiːmi;bounou=bˈuːnuː;ziyech=zˈɪjɛk;amrabat=ˈæmɹəbæt;mané=mˈænA;koulibaly=kˌuːlibˈæli;kudus=kˈuːdəs;mitoma=mɪtˈQmə;kubo=kˈuːbQ;endo=ˈɛndQ;minamino=mˌɪnəmˈiːnQ;kane=kˈAn;bellingham=bˈɛlɪŋəm;foden=fˈQdən;palmer=pˈɑːmə;rice=ɹˈIs;mainoo=mˈAnuː;eze=ˈɛzA;guéhi=ɡˈAi;alexander-arnold=ˌælɪɡzˈɑːndə ˈɑːnəld;mctominay=məktˈɒmɪnA;calafiori=kˌæləfiˈɔːɹi;tonali=tənˈæli;zubimendi=zˌuːbɪmˈɛndi;merino=məɹˈiːnQ;gyokeres=jˈɜːkəɹɛʃ;ekitike=ɪkˈiːtikA;wirtz=vˈɪəts;woltemade=vˈɒltəmɑːdə;havertz=hˈævəts;rüdiger=ɹˈuːdɪɡə;schlotterbeck=ʃlˈɒtəbɛk;adeyemi=ˌædəjˈAmi;gakpo=ɡˈækpQ;gravenberch=ɡɹˈɑːvənbɜːk;frimpong=fɹˈɪmpɒŋ;de jong=də jˈɒŋ;de ligt=də lˈɪkt;dumfries=dˈʊmfɹiːs;simons=sˈiːmɒnz;reijnders=ɹˈIndəz;doku=dˈɒkuː;lukaku=luːkˈɑːkuː;trossard=tɹˈɒsɑː;openda=ɒpˈɛndə;tielemans=tˈiːləmænz;zirkzee=zˈɜːkzi;ugarte=uːɡˈɑːtA;mbeumo=mbˈWmQ;cunha=kˈuːnjə;šeško=ʃˈɛʃkQ;amad=ˈæmæd;dorgu=dˈɔːɡuː;yoro=jˈɒɹQ;chukwuemeka=ʧˌʊkwuəmˈɛkə;chukwueze=ʧˌʊkwuˈAzA;aubameyang=ˌQbəməjˈæŋ;gomes=ɡˈQmɛz;martins=mˈɑːtɪnz;leonardo=lˌAənˈɑːdQ;touré=tˈʊəɹA;jørgensen=jˈɜːɡənsən;pogba=pˈɒɡbə;dolberg=dˈɒlbɜːɡ;wan-bissaka=wɒn bɪsˈɑːkə;aouar=ˈæwɑː;emerson=ˈɛməsən;gerson=ʤˈɜːsən;muani=mwˈɑːni;onuachu=ˌɒnuˈɑːʧuː;okafor=ˈɒkəfɔː;ndoye=ndˈY;mvogo=mvˈQɡQ;beukema=bˈɜːkəmə;man=mˈæn;suzuki=suːzˈuːki;pereira=pəɹˈAɹə;alberto=ælbˈɛətQ;moutinho=muːtˈiːnjQ;henrique=ɛnɹˈiːkA;richarlison=ɹɪʧˈɑːlɪsən;ortiz=ɔːtˈiːz;larsson=lˈɑːsən;larsen=lˈɑːsən;lucas=lˈuːkəs;beraldo=bɛɹˈældQ;watanabe=wˌætənˈɑːbA;guimarães=ɡˌiməɹˈInz;magalhães=mˌæɡəljˈInz;moraes=mɔːɹˈIs;xhaka=ʤˈækə;schick=ʃˈɪk;nmecha=nmˈɛʧə;soulé=suːlˈA;mukiele=mˌuːkiˈɛlA;lukeba=luːkˈAbə;mateta=mətˈɛtə;ndiaye=ndjˈI;gueye=ɡˈA;guendouzi=ɡˌɛnduːzˈi;simeone=sˌɪmiˈQni;antony=ˈæntəni;thauvin=tQvˈæn;zakaria=zˌækəɹˈiːə;cash=kˈæʃ;brown=bɹˈWn;hernandez=ɛənˈændɛz;hernández=ɛənˈændɛz;garcia=ɡɑːsˈiːə;garcía=ɡɑːsˈiːə;trincão=tɹiŋkˈW;cancelo=kænsˈɛlQ;gonçalves=ɡɒnsˈælvɛz;horta=ˈɔːtə;thiago=tiˈɑːɡQ;pedro=pˈɛdɹQ;marquinhos=mɑːkˈiːnjQs;costa=kˈɒstə;ramos=ɹˈɑːmQs;santos=sˈæntɒs;martinelli=mˌɑːtɪnˈɛli;talisca=təlˈɪskə;murillo=mʊɹˈɪlQ;savinho=səvˈiːnjQ;fabinho=fæbˈiːnjQ;wesley=wˈɛzli;timber=tˈɪmbə;alvarez=ˈælvəɹɛz;sommer=zˈɒmə;stach=ʃtˈæk;gnabry=njˈɑːbɹi;goretzka=ɡəɹˈɛtskə;ryerson=ɹˈIəsən;schjelderup=ʃˈɛldəɹʊp;huijsen=hˈYsən;schouten=skˈWtən;de gea=də hˈAə;de paul=də pˈɔːl;de frutos=də fɹˈuːtQs;marmoush=mɑːmˈuːʃ;mazraoui=mæzɹˈWi;ezzalzouli=ˌɛzəlzˈuːli;el kaabi=ɛl kˈɑːbi;guirassy=ɡɪɹˈæsi;tapsoba=tæpsˈQbə;saibari=sIbˈɑːɹi;tolisso=tɒlˈiːsQ;digne=dˈiːnjə;truffert=tɹuːfˈɛə;kökçü=kˈɜːkʧuː;kadıoğlu=kˌædiˈQluː;yılmaz=jˈɪlmæz;yilmaz=jˈɪlmæz;kulusevski=kˌuːluːsˈɛfski;tzolis=tsˈɒlɪs;fortounis=fɔːtˈuːnɪs;pavlidis=pævlˈiːdɪs;khusanov=kuːsˈɑːnɒv;iwobi=ɪwˈQbi;kean=kˈiːn;balde=bˈældA;gila=hˈiːlə;gouiri=ɡwˈiəɹi;thiaw=ʧˈW;semenyo=səmˈɛnjQ;onana=ɒnˈɑːnə;hjulmand=jˈuːlmænd;højbjerg=hˈYbjɜːɡ;mcginn=məɡˈɪn;hancko=hˈænskQ;can=ʤˈæn;bremer=bɹˈɛmə;kamara=kəmˈɑːɹə;lópez=lˈQpɛz;torres=tˈɒɹɛs;ruiz=ɹuːˈiːθ;cucurella=kˌuːkəɹˈɛlə;llorente=jɒɹˈɛntA;vitinha=vɪtˈiːnjə;raya=ɹˈIə;kimpembe=kɪmpˈɛmbA;tah=tˈɑː;dybala=dɪbˈɑːlə;locatelli=lˌɒkətˈɛli;laporte=ləpˈɔːt;baumgartner=bˈWmɡɑːtnə;sesko=ʃˈɛʃkQ;szczesny=ʧˈɛzni;senesi=sənˈɛsi;orbán=ˈɔːbæn;gulácsi=ɡˈuːlɑːʧi;milinković-savić=mɪlˌɪnkəvɪʧ sˈævɪʧ;brandt=bɹˈænt;zaïre-emery=zɑːˈiəɹ ˈɛməɹi;ndidi=ndˈiːdi;ekitiké=ɪkˈiːtikA;botman=bˈɒtmən;lammens=lˈæmənz;verbruggen=vəbɹˈʊɡən;veiga=vˈAɡə;udogie=uːdˈɒʤi;traoré=tɹWɹˈA;van den berg=van dɛn bˈɜːɡ;le normand=lə nɔːmˈɒn;thuram=tuːɹˈæm""".split(";"))}
# Common surnames, so a player made in the creator is likely to be called by name.
COMMON = """Smith Jones Taylor Brown Wilson Johnson Davies Evans Thomas Roberts Walker Wright Robinson Thompson White Hughes Edwards Green Hall Wood Harris Lewis Martin Jackson Clarke Clark Turner Hill Cooper Ward Moore Morris King Watson Baker Harrison Morgan Patel Young Allen Mitchell James Anderson Phillips Lee Bell Parker Davis Bennett Miller Cook Shaw Cox Richardson Carter Collins Marshall Bailey Gray Adams Murphy Murray Kelly Simpson Ellis Hunt Webb Mason Knight Butler Barnes Palmer Stevens Fox Rogers Reid Graham Campbell Stewart Ross Henderson Grant Hamilton Blake Cole Reynolds Hudson Owen Hart Stone Fisher Ford West Lane Day Cross Black Rose Banks Wells Bishop Sutton Page Hayes Dixon Newman Woods Porter Hunter Hawkins Jordan Francis Dawson Bradley Freeman Perry Powell Price Russell Ryan Sanders Scott Spencer Sullivan Washington Watts Williamson Garcia Martinez Hernandez Lopez Gonzalez Perez Sanchez Ramirez Torres Flores Rivera Gomez Diaz Reyes Cruz Morales Gutierrez Ortiz Chavez Ramos Ruiz Mendoza Alvarez Castillo Jimenez Vasquez Romero Moreno Herrera Medina Aguilar Vargas Castro Guzman Fernandez Mendez Munoz Salazar Soto Garza Santos Oliveira Souza Pereira Lima Ferreira Costa Almeida Carvalho Ribeiro Gomes Martins Rocha Barbosa Alves Cardoso Teixeira Rossi Russo Ferrari Esposito Bianchi Romano Colombo Ricci Marino Greco Bruno Gallo Conti Müller Schmidt Schneider Fischer Weber Meyer Wagner Becker Schulz Hoffmann Koch Bauer Richter Klein Wolf Neumann Schwarz Zimmermann Braun Hofmann Hartmann Krüger Lange Dubois Durand Leroy Moreau Simon Laurent Lefebvre Michel Bertrand Roux Fournier Girard Bonnet Dupont Lambert Fontaine Mercier Blanc Garnier Faure de Jong Jansen de Vries van den Berg Bakker Visser Smit Meijer Mulder Bos Vos Peters Hendriks Dekker Johansson Andersson Karlsson Nilsson Eriksson Larsson Olsson Persson Hansen Johansen Olsen Larsen Andersen Pedersen Nielsen Jensen Christensen Rasmussen Novak Horvat Nowak Kowalski Wisniewski Wojcik Kaminski Zielinski Ivanov Petrov Popov Kovac Kovacs Nagy Szabo Yilmaz Kaya Demir Çelik Şahin Yıldız Öztürk Aydın Arslan Doğan Papadopoulos Okafor Okoro Eze Nwosu Adeyemi Adebayo Balogun Ogunleye Musa Ibrahim Abubakar Bello Mensah Owusu Boateng Asante Appiah Osei Addo Amoah Diallo Diop Ndiaye Fall Gueye Sarr Sow Ba Camara Traoré Coulibaly Koné Touré Keita Cissé Konaté Sissoko Ouattara Kouassi Yao Bamba Kabongo Kalala Ilunga Mbuyi Tshibangu Kasongo Mukendi Kabeya Ngoy Mutombo Lukaku Mbemba Banza Kalonji Lumumba Mwamba Nkosi Dlamini Ndlovu Khumalo Mokoena Zulu Moyo Phiri Banda Tembo Mwale Kamara Conteh Bangura Sesay Koroma Kamau Mwangi Otieno Ochieng Wanjiru Abebe Tesfaye Haile Mohamed Ahmed Ali Hassan Hussein Omar Osman Yusuf Abdi Khan Ahmad Hussain Malik Shah Iqbal Begum Rahman Chowdhury Singh Kaur Kumar Sharma Gupta Verma Wang Li Zhang Liu Chen Yang Huang Zhao Wu Zhou Xu Sun Ma Zhu Hu Guo Lin He Nguyen Tran Le Pham Hoang Phan Vu Dang Kim Park Choi Jung Kang Cho Yoon Jang Lim Tanaka Suzuki Sato Watanabe Ito Yamamoto Nakamura Kobayashi Kato Yoshida Yamada Sasaki Silva Baptiste Pierre Joseph Charles Charlton""".replace("de Jong", "de_Jong").replace("de Vries", "de_Vries").replace("van den Berg", "van_den_Berg").split()
NICK = ["The Wizard", "The Rocket", "The Boss", "The Kid", "The Captain", "The Magician", "The Machine", "The Flash", "The Bull", "The Fox", "The Star", "The Prince", "The King", "Maverick", "Ace", "Champ", "Lightning", "Number Ten"]
