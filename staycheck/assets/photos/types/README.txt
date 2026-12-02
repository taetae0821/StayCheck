시연 영상용 AI 생성 이미지 폴더

실제 사진(assets/photos/ 또는 관광공사 API)이 없는 숙소에
숙소 유형별 이미지를 보여 줍니다. 앱 화면에는 항상 'AI 생성 이미지' 표시가 붙습니다.

파일 이름 (jpg / png / webp, 가로:세로 4:3, 1200x900 권장)
  모텔.jpg          → 모텔·여관 192곳 (3장 추천: 모텔.jpg, 모텔_2.jpg, 모텔_3.jpg)
  기타.jpg          → 숙박업(생활) 등 156곳 (3장 추천)
  호텔.jpg          → 호텔 106곳 (2~3장 추천)
  펜션.jpg          → 47곳
  게스트하우스.jpg  → 13곳
  풀빌라.jpg        → 7곳
  리조트.jpg        → 1곳
  객실.jpg          → 숙소 상세의 객실 선택 썸네일
같은 유형에 여러 장이면 숙소마다 골고루 나눠서 보여 줍니다.
없는 유형은 기타.jpg 를 쓰고, 기타.jpg 도 없으면 '사진 준비 중'이 나옵니다.

생성 프롬프트 예시 (영문이 결과가 안정적입니다. 간판·글자·사람은 빼는 게 좋습니다)
  호텔:   Exterior of a modern mid-size business hotel near the beach in Gangneung, South Korea, daytime, clear sky, realistic photo, no text, no signage, no people
  모텔:   Exterior of a clean small Korean motel building on a quiet street, evening, warm lights, realistic photo, no text, no signage, no people
  기타:   Clean, bright standard Korean hotel room with a double bed and white linens, window with soft daylight, realistic photo, no text, no people
  펜션:   Wooden Korean pension house with a small garden and deck, near the coast, daytime, realistic photo, no text, no people
  게스트하우스: Cozy guesthouse common room with bunk beds visible, bright and tidy, realistic photo, no text, no people
  리조트: Large seaside resort condominium building facing the East Sea of Korea, daytime, realistic photo, no text, no people
  풀빌라: Private pool villa with a small indoor pool and modern interior, realistic photo, no text, no people
  객실:   Standard twin hotel room with two single beds, desk, clean white linens, realistic photo, no text, no people

이미지를 넣은 뒤에는 앱을 다시 빌드(flutter run)해야 보입니다.
