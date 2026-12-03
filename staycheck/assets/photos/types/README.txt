시연 영상용 AI 생성 이미지 폴더

실제 사진(assets/photos/ 또는 관광공사 API)이 없는 숙소에
숙소 유형별 이미지를 보여 줍니다. 앱 화면에는 항상 'AI 생성 이미지' 표시가 붙습니다.

파일 이름 = (번호_) + 어떤 유형에 쓸지 정하는 앞부분 + 아무 설명
  앞의 번호(01_, 02_ …)는 무시합니다: 01_beach_hotel.jpg → beach_hotel
  예) hotel_beach_02.jpg, motel_evening_02.jpg, pension_cabin_03.png
  이름이 이 말로 시작하면 그 유형에 들어갑니다 (lib/data.dart 의 aiPoolPrefixes):
    호텔        hotel, city_hotel, apartment_hotel
    모텔·여관   motel, city_hotel, room_double, hotel_room_double, other_room
    기타        apartment_hotel, motel_building, other_room, room_double,
                ocean_view_room, wooden_suite, hanok_stay
    펜션        pension, wooden_suite, hanok_stay
    게스트하우스 guesthouse, hanok_stay
    풀빌라      pool_villa, indoor_pool
    리조트      resort, coastal_resort
    객실(썸네일) guest_room, room_, hotel_room, hotel_twin_room, hotel_suite,
                other_room, ocean_view_room, wooden_suite
  한글 이름(호텔.jpg, 모텔_2.jpg 등)도 됩니다.

학생 앱에 보이는 숙소(운영자가 있는 숙소)부터 나눠 주고, 그 숙소들끼리는 사진이
겹치지 않습니다. 숙소마다 대표 사진 1장 + 객실 사진 2장을 받아 상세 화면에서 넘겨 볼 수 있습니다.
새 유형 이름(beach_hotel, night_hotel, garden_pension, wood_cabin, hanok,
double_room, twin_room, guest_suite, ocean_suite, ocean_lounge, resort_pool 등)은
lib/data.dart 의 aiPoolPrefixes 에 있습니다.
사진을 더 넣을수록 한 사진이 쓰이는 숙소 수가 줄어듭니다.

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
