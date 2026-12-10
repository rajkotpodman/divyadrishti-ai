import '../models/agent_models.dart';

class InterviewFlowData {
  static bool _matchesOption(String? actual, List<String> targets) {
    if (actual == null) return false;
    final norm = actual.trim().toLowerCase();
    return targets.any((t) => t.toLowerCase() == norm);
  }

  static final List<InterviewQuestion> allQuestions = [
    // Category 1: Birth & Basic Details (5)
    const InterviewQuestion(
      id: 'q1_name',
      categoryKey: 'જન્મ અને પ્રાથમિક વિગતો',
      type: QuestionType.textOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારું પૂરું નામ શું છે?',
        AppLanguage.hiIN: 'आपका पूरा नाम क्या है?',
        AppLanguage.enIN: 'What is your full name?',
      },
    ),
    const InterviewQuestion(
      id: 'q2_gender',
      categoryKey: 'જન્મ અને પ્રાથમિક વિગતો',
      type: QuestionType.choice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારી જાતિ (પુરુષ કે સ્ત્રી) જણાવો.',
        AppLanguage.hiIN: 'अपना लिंग (पुरुष या महिला) बताएं।',
        AppLanguage.enIN: 'Please select your gender.',
      },
      localizedOptions: {
        AppLanguage.guIN: ['પુરુષ', 'સ્ત્રી', 'અન્ય'],
        AppLanguage.hiIN: ['पुरुष', 'महिला', 'अन्य'],
        AppLanguage.enIN: ['Male', 'Female', 'Other'],
      },
    ),
    const InterviewQuestion(
      id: 'q3_dob',
      categoryKey: 'જન્મ અને પ્રાથમિક વિગતો',
      type: QuestionType.date,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારી જન્મ તારીખ શું છે?',
        AppLanguage.hiIN: 'आपकी जन्म तिथि क्या है?',
        AppLanguage.enIN: 'What is your date of birth?',
      },
    ),
    const InterviewQuestion(
      id: 'q4_birth_place',
      categoryKey: 'જન્મ અને પ્રાથમિક વિગતો',
      type: QuestionType.textOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN:
            'તમારું જન્મસ્થળ કયા રાજ્યમાં, કયા જિલ્લામાં અને કયા ગામ કે શહેરમાં છે?',
        AppLanguage.hiIN:
            'आपका जन्मस्थान किस राज्य, जिले और गाँव या शहर में है?',
        AppLanguage.enIN:
            'What is your birth place (State, District, and City/Village)?',
      },
    ),
    const InterviewQuestion(
      id: 'q5_birth_time',
      categoryKey: 'જન્મ અને પ્રાથમિક વિગતો',
      type: QuestionType.time,
      required: true,
      localizedText: {
        AppLanguage.guIN:
            'તમારો જન્મનો સમય શું હતો? (સવારના કે રાતના તે ખાસ જણાવજો)',
        AppLanguage.hiIN:
            'आपका जन्म समय क्या था? (सुबह या रात का विशेष रूप से बताएं)',
        AppLanguage.enIN: 'What was your exact birth time (AM/PM)?',
      },
    ),

    // Category 2: Education, Job & Business (5)
    const InterviewQuestion(
      id: 'q6_occupation_type',
      categoryKey: 'અભ્યાસ, નોકરી અને ધંધો',
      type: QuestionType.choice,
      required: true,
      localizedText: {
        AppLanguage.guIN:
            'તમે અત્યારે શું કરો છો? અભ્યાસ કરો છો, નોકરી કરો છો કે ધંધો કરો છો?',
        AppLanguage.hiIN:
            'आप अभी क्या करते हैं? पढ़ाई, नौकरी या व्यवसाय?',
        AppLanguage.enIN:
            'What do you currently do? Study, Job, Business, or Homemaker?',
      },
      localizedOptions: {
        AppLanguage.guIN: ['અભ્યાસ', 'નોકરી', 'ધંધો', 'ગૃહિણી/અન્ય'],
        AppLanguage.hiIN: ['पढ़ाई', 'नौकरी', 'व्यवसाय', 'गृहिणी/अन्य'],
        AppLanguage.enIN: ['Study', 'Job', 'Business', 'Homemaker/Other'],
      },
    ),
    InterviewQuestion(
      id: 'q7_study_field',
      categoryKey: 'અભ્યાસ, નોકરી અને ધંધો',
      type: QuestionType.textOrVoice,
      required: false,
      localizedText: const {
        AppLanguage.guIN: 'તમે શેમાં અભ્યાસ કરો છો?',
        AppLanguage.hiIN: 'आप किस विषय में पढ़ाई कर रहे हैं?',
        AppLanguage.enIN: 'What field or course are you studying?',
      },
      condition: (a) =>
          _matchesOption(a['q6_occupation_type'], ['અભ્યાસ', 'पढ़ाई', 'Study']),
    ),
    InterviewQuestion(
      id: 'q8_job_income',
      categoryKey: 'અભ્યાસ, નોકરી અને ધંધો',
      type: QuestionType.numberOrVoice,
      required: false,
      localizedText: const {
        AppLanguage.guIN: 'નોકરીમાં તમારી માસિક આવક કેટલી છે?',
        AppLanguage.hiIN: 'नौकरी में आपकी मासिक आय कितनी है?',
        AppLanguage.enIN: 'What is your monthly income from your job?',
      },
      condition: (a) =>
          _matchesOption(a['q6_occupation_type'], ['નોકરી', 'नौकरी', 'Job']),
    ),
    InterviewQuestion(
      id: 'q9_business_type',
      categoryKey: 'અભ્યાસ, નોકરી અને ધંધો',
      type: QuestionType.textOrVoice,
      required: false,
      localizedText: const {
        AppLanguage.guIN: 'તમે શેનો ધંધો કરો છો?',
        AppLanguage.hiIN: 'आप किस चीज़ का व्यवसाय करते हैं?',
        AppLanguage.enIN: 'What kind of business do you run?',
      },
      condition: (a) => _matchesOption(
          a['q6_occupation_type'], ['ધંધો', 'व्यवसाय', 'Business']),
    ),
    InterviewQuestion(
      id: 'q10_business_income',
      categoryKey: 'અભ્યાસ, નોકરી અને ધંધો',
      type: QuestionType.numberOrVoice,
      required: false,
      localizedText: const {
        AppLanguage.guIN: 'ધંધામાંથી તમારી માસિક આવક અંદાજિત કેટલી છે?',
        AppLanguage.hiIN: 'व्यवसाय से आपकी अनुमानित मासिक आय कितनी है?',
        AppLanguage.enIN: 'What is your estimated monthly business income?',
      },
      condition: (a) => _matchesOption(
          a['q6_occupation_type'], ['ધંધો', 'व्यवसाय', 'Business']),
    ),

    // Category 3: Family, Parents, Siblings & Marriage (12)
    const InterviewQuestion(
      id: 'q11_family_members',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.textOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારા કુટુંબમાં કોણ કોણ છે અને કોની કેટલી ઉંમર છે?',
        AppLanguage.hiIN: 'आपके परिवार में कौन-कौन हैं और उनकी उम्र क्या है?',
        AppLanguage.enIN:
            'Who are the members of your family and what are their ages?',
      },
    ),
    const InterviewQuestion(
      id: 'q11a_father_occupation',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.textOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારા પિતાજી (ફાધર) શું કરે છે?',
        AppLanguage.hiIN: 'आपके पिताजी क्या करते हैं?',
        AppLanguage.enIN: 'What is your father’s occupation?',
      },
    ),
    const InterviewQuestion(
      id: 'q11b_father_income',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.numberOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારા પિતાજીની અંદાજિત માસિક અથવા વાર્ષિક આવક કેટલી છે?',
        AppLanguage.hiIN: 'आपके पिताजी की अनुमानित मासिक या वार्षिक आय कितनी है?',
        AppLanguage.enIN: 'What is your father’s estimated monthly or annual income?',
      },
    ),
    const InterviewQuestion(
      id: 'q11c_mother_occupation',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.textOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારા માતાજી (મધર) શું કરે છે? (ગૃહિણી કે નોકરી/ધંધો)',
        AppLanguage.hiIN: 'आपकी माताजी क्या करती हैं? (गृहिणी या नौकरी/व्यवसाय)',
        AppLanguage.enIN: 'What does your mother do? (Homemaker or working)',
      },
    ),
    const InterviewQuestion(
      id: 'q11d_brothers_details',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.textOrVoice,
      required: false,
      localizedText: {
        AppLanguage.guIN: 'તમારા ભાઈ (બ્રધર) કેટલા છે અને તેઓ શું કરે છે?',
        AppLanguage.hiIN: 'आपके कितने भाई हैं और वे क्या करते हैं?',
        AppLanguage.enIN: 'How many brothers do you have and what do they do?',
      },
    ),
    const InterviewQuestion(
      id: 'q11e_sisters_details',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.textOrVoice,
      required: false,
      localizedText: {
        AppLanguage.guIN: 'તમારી બહેન (સિસ્ટર) કેટલી છે અને તેઓ શું કરે છે?',
        AppLanguage.hiIN: 'आपकी कितनी बहनें हैं और वे क्या करती हैं?',
        AppLanguage.enIN: 'How many sisters do you have and what do they do?',
      },
    ),
    const InterviewQuestion(
      id: 'q12_marital_status',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.choice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમે પરણિત છો કે અપરણિત?',
        AppLanguage.hiIN: 'क्या आप विवाहित हैं या अविवाहित?',
        AppLanguage.enIN: 'Are you married or unmarried?',
      },
      localizedOptions: {
        AppLanguage.guIN: ['પરણિત', 'અપરણિત'],
        AppLanguage.hiIN: ['विवाहित', 'अविवाहित'],
        AppLanguage.enIN: ['Married', 'Unmarried'],
      },
    ),
    InterviewQuestion(
      id: 'q13_spouse_occupation',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.choice,
      required: false,
      localizedText: const {
        AppLanguage.guIN:
            'તમારા જીવનસાથી (પત્ની/પતિ) શું કરે છે? ઘરકામ સંભાળે છે કે કમાય છે?',
        AppLanguage.hiIN:
            'आपके जीवनसाथी (पत्नी/पति) क्या करते हैं? घर का काम या कमाते हैं?',
        AppLanguage.enIN: 'What does your spouse do? Homemaker or earning?',
      },
      localizedOptions: const {
        AppLanguage.guIN: ['ગૃહિણી/ઘરકામ', 'નોકરી/ધંધો (કમાય છે)'],
        AppLanguage.hiIN: ['गृहिणी/घर का काम', 'नौकरी/व्यवसाय (कमाते हैं)'],
        AppLanguage.enIN: ['Homemaker', 'Working/Earning'],
      },
      condition: (a) => _matchesOption(
          a['q12_marital_status'], ['પરણિત', 'विवाहित', 'Married']),
    ),
    InterviewQuestion(
      id: 'q14_spouse_income',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.numberOrVoice,
      required: false,
      localizedText: const {
        AppLanguage.guIN: 'તેમની માસિક આવક કેટલી છે?',
        AppLanguage.hiIN: 'उनकी मासिक आय कितनी है?',
        AppLanguage.enIN: 'What is your spouse’s monthly income?',
      },
      condition: (a) => _matchesOption(a['q13_spouse_occupation'],
          ['નોકરી/ધંધો (કમાય છે)', 'नौकरी/व्यवसाय (कमाते हैं)', 'Working/Earning']),
    ),
    const InterviewQuestion(
      id: 'q15_living_status',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.choice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમે સહકુટુંબમાં રહો છો કે એકલા રહો છો?',
        AppLanguage.hiIN: 'क्या आप संयुक्त परिवार में रहते हैं या अकेले?',
        AppLanguage.enIN: 'Do you live in a joint family or alone?',
      },
      localizedOptions: {
        AppLanguage.guIN: ['સહકુટુંબ', 'એકલા'],
        AppLanguage.hiIN: ['संयुक्त परिवार', 'अकेले'],
        AppLanguage.enIN: ['Joint Family', 'Alone'],
      },
    ),
    InterviewQuestion(
      id: 'q16_family_total_income',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.numberOrVoice,
      required: false,
      localizedText: const {
        AppLanguage.guIN: 'તમારા આખા ઘરની કુલ માસિક આવક કેટલી છે?',
        AppLanguage.hiIN: 'आपके पूरे परिवार की कुल मासिक आय कितनी है?',
        AppLanguage.enIN: 'What is your entire family’s total monthly income?',
      },
      condition: (a) => _matchesOption(
          a['q15_living_status'], ['સહકુટુંબ', 'संयुक्त परिवार', 'Joint Family']),
    ),
    const InterviewQuestion(
      id: 'q16b_family_annual_income',
      categoryKey: 'કુટુંબ અને લગ્નજીવન',
      type: QuestionType.numberOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારા કુટુંબની ટોટલ વાર્ષિક આવક અંદાજિત કેટલી છે?',
        AppLanguage.hiIN: 'आपके परिवार की कुल वार्षिक आय लगभग कितनी है?',
        AppLanguage.enIN: 'What is your family’s estimated total annual income?',
      },
    ),

    // Category 4: House, Assets & Expenses (6)
    const InterviewQuestion(
      id: 'q17_house_type',
      categoryKey: 'ઘર, મિલકત અને ખર્ચ',
      type: QuestionType.choice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમે રહો છો તે પોતાનું ઘર છે કે ભાડાનું મકાન છે?',
        AppLanguage.hiIN: 'आप जिस घर में रहते हैं वह अपना है या किराए का?',
        AppLanguage.enIN: 'Is your current residence self-owned or rented?',
      },
      localizedOptions: {
        AppLanguage.guIN: ['પોતાનું ઘર', 'ભાડાનું મકાન'],
        AppLanguage.hiIN: ['अपना घर', 'किराए का मकान'],
        AppLanguage.enIN: ['Own House', 'Rented House'],
      },
    ),
    InterviewQuestion(
      id: 'q18_house_rent',
      categoryKey: 'ઘર, મિલકત અને ખર્ચ',
      type: QuestionType.numberOrVoice,
      required: false,
      localizedText: const {
        AppLanguage.guIN: 'તમારું માસિક ભાડું કેટલું છે?',
        AppLanguage.hiIN: 'आपका मासिक किराया कितना है?',
        AppLanguage.enIN: 'What is your monthly house rent?',
      },
      condition: (a) => _matchesOption(
          a['q17_house_type'], ['ભાડાનું મકાન', 'किराए का मकान', 'Rented House']),
    ),
    InterviewQuestion(
      id: 'q19_house_value',
      categoryKey: 'ઘર, મિલકત અને ખર્ચ',
      type: QuestionType.numberOrVoice,
      required: false,
      localizedText: const {
        AppLanguage.guIN: 'હાલ તમારા ઘરની અંદાજિત કિંમત કેટલી હશે?',
        AppLanguage.hiIN: 'वर्तमान में आपके घर की अनुमानित कीमत क्या होगी?',
        AppLanguage.enIN: 'What is the estimated current value of your house?',
      },
      condition: (a) => _matchesOption(
          a['q17_house_type'], ['પોતાનું ઘર', 'अपना घर', 'Own House']),
    ),
    const InterviewQuestion(
      id: 'q20_assets_list',
      categoryKey: 'ઘર, મિલકત અને ખર્ચ',
      type: QuestionType.textOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN:
            'હાલ તમારી પાસે મિલકતમાં શું શું છે? (જેમ કે જમીન, મકાન, સોનું, રોકાણ વગેરે)',
        AppLanguage.hiIN:
            'वर्तमान में आपके पास संपत्ति में क्या-क्या है? (जैसे ज़मीन, घर, सोना, निवेश आदि)',
        AppLanguage.enIN:
            'What assets do you currently own (land, house, gold, investments, etc.)?',
      },
    ),
    const InterviewQuestion(
      id: 'q21_total_net_worth',
      categoryKey: 'ઘર, મિલકત અને ખર્ચ',
      type: QuestionType.textOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN:
            'તમારી બચત, રોકાણ અને સ્થાવર મિલકત બધું મળીને તમારી પોતાની ટોટલ મિલકત અંદાજિત કેટલાની થતી હશે?',
        AppLanguage.hiIN:
            'आपकी बचत, निवेश और अचल संपत्ति मिलाकर आपकी कुल संपत्ति लगभग कितनी होगी?',
        AppLanguage.enIN:
            'What is your estimated total net worth across savings, investments, and property?',
      },
    ),
    const InterviewQuestion(
      id: 'q22_monthly_expense',
      categoryKey: 'ઘર, મિલકત અને ખર્ચ',
      type: QuestionType.numberOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારા ઘરનો ટોટલ માસિક ખર્ચ કેટલો છે?',
        AppLanguage.hiIN: 'आपके घर का कुल मासिक खर्च कितना है?',
        AppLanguage.enIN: 'What is your total monthly household expense?',
      },
    ),

    // Category 5: Health, Religion & Physical Details (6)
    const InterviewQuestion(
      id: 'q23_health_issue',
      categoryKey: 'આરોગ્ય, ધર્મ અને શારીરિક વિગતો',
      type: QuestionType.choice,
      required: true,
      localizedText: {
        AppLanguage.guIN:
            'શું તમારા ઘરમાં તમને કે ઘરના કોઈ પણ સભ્યને કોઈ પરમેનેન્ટ (લાંબા ગાળાની) બીમારી છે?',
        AppLanguage.hiIN:
            'क्या आपके घर में आपको या किसी सदस्य को कोई स्थायी (लंबे समय की) बीमारी है?',
        AppLanguage.enIN:
            'Do you or any family member have any permanent/chronic health condition?',
      },
      localizedOptions: {
        AppLanguage.guIN: ['હા', 'ના'],
        AppLanguage.hiIN: ['हाँ', 'नहीं'],
        AppLanguage.enIN: ['Yes', 'No'],
      },
    ),
    InterviewQuestion(
      id: 'q24_health_details',
      categoryKey: 'આરોગ્ય, ધર્મ અને શારીરિક વિગતો',
      type: QuestionType.textOrVoice,
      required: false,
      localizedText: const {
        AppLanguage.guIN: 'કોને અને કઈ બીમારી છે તે જણાવશો?',
        AppLanguage.hiIN: 'किसे और कौन सी बीमारी है, कृपया बताएं?',
        AppLanguage.enIN: 'Who has the condition and what is it?',
      },
      condition: (a) =>
          _matchesOption(a['q23_health_issue'], ['હા', 'हाँ', 'Yes']),
    ),
    const InterviewQuestion(
      id: 'q25_religion',
      categoryKey: 'આરોગ્ય, ધર્મ અને શારીરિક વિગતો',
      type: QuestionType.textOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારો ધર્મ કયો છે?',
        AppLanguage.hiIN: 'आपका धर्म क्या है?',
        AppLanguage.enIN: 'What is your religion?',
      },
    ),
    const InterviewQuestion(
      id: 'q26_caste',
      categoryKey: 'આરોગ્ય, ધર્મ અને શારીરિક વિગતો',
      type: QuestionType.textOrVoice,
      required: false,
      localizedText: {
        AppLanguage.guIN: 'તમારી જ્ઞાતિ (કાસ્ટ) કઈ છે? (મરજિયાત)',
        AppLanguage.hiIN: 'आपकी जाति (कास्ट) क्या है? (वैकल्पिक)',
        AppLanguage.enIN: 'What is your caste/community? (Optional)',
      },
    ),
    const InterviewQuestion(
      id: 'q27_height',
      categoryKey: 'આરોગ્ય, ધર્મ અને શારીરિક વિગતો',
      type: QuestionType.textOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારી ઊંચાઈ કેટલી છે? (ફૂટ/ઈંચ અથવા સેન્ટીમીટરમાં)',
        AppLanguage.hiIN: 'आपकी ऊंचाई कितनी है? (फीट/इंच या सेंटीमीटर में)',
        AppLanguage.enIN: 'What is your height? (in ft/inches or cm)',
      },
    ),
    const InterviewQuestion(
      id: 'q28_weight',
      categoryKey: 'આરોગ્ય, ધર્મ અને શારીરિક વિગતો',
      type: QuestionType.numberOrVoice,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારો વજન કેટલા કિલો છે?',
        AppLanguage.hiIN: 'आपका वजन कितने किलो है?',
        AppLanguage.enIN: 'What is your weight in kg?',
      },
    ),

    // Category 6: Photo Uploads (Palmistry & Samudrik Shastra) (5)
    const InterviewQuestion(
      id: 'p3_left_palm',
      categoryKey: 'ફોટો અપલોડ (હસ્તરેખા અને સામુદ્રિક શાસ્ત્ર)',
      type: QuestionType.imageUpload,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારા ડાબા હાથની હથેળીનો ક્લિયર ફોટો અપલોડ કરો.',
        AppLanguage.hiIN: 'अपने बाएँ हाथ की हथेली का स्पष्ट फोटो अपलोड करें।',
        AppLanguage.enIN: 'Upload a clear photo of your Left Palm.',
      },
    ),
    const InterviewQuestion(
      id: 'p4_right_palm',
      categoryKey: 'ફોટો અપલોડ (હસ્તરેખા અને સામુદ્રિક શાસ્ત્ર)',
      type: QuestionType.imageUpload,
      required: true,
      localizedText: {
        AppLanguage.guIN: 'તમારા જમણા હાથની હથેળીનો ક્લિયર ફોટો અપલોડ કરો.',
        AppLanguage.hiIN: 'अपने दाएँ हाथ की हथेली का स्पष्ट फोटो अपलोड करें।',
        AppLanguage.enIN: 'Upload a clear photo of your Right Palm.',
      },
    ),
    const InterviewQuestion(
      id: 'p1_full_photo',
      categoryKey: 'ફોટો અપલોડ (હસ્તરેખા અને સામુદ્રિક શાસ્ત્ર)',
      type: QuestionType.imageUpload,
      required: true,
      localizedText: {
        AppLanguage.guIN:
            'હવે તમારો એક ક્લિયર ફૂલ ફોટો (માથાથી પગ સુધીનો) અપલોડ કરો.',
        AppLanguage.hiIN:
            'अब अपना एक स्पष्ट फुल फोटो (सिर से पैर तक) अपलोड करें।',
        AppLanguage.enIN: 'Upload a clear Full-Body photo (head to toe).',
      },
    ),
    const InterviewQuestion(
      id: 'p2_face_photo',
      categoryKey: 'ફોટો અપલોડ (હસ્તરેખા અને સામુદ્રિક શાસ્ત્ર)',
      type: QuestionType.imageUpload,
      required: true,
      localizedText: {
        AppLanguage.guIN:
            'તમારા ચહેરાનો (ફેસનો) એક ક્લિયર અને સીધો ફોટો અપલોડ કરો.',
        AppLanguage.hiIN: 'अपने चेहरे का एक स्पष्ट और सीधा फोटो अपलोड करें।',
        AppLanguage.enIN: 'Upload a clear front-facing Face photo.',
      },
    ),
    const InterviewQuestion(
      id: 'p5_family_photo',
      categoryKey: 'ફોટો અપલોડ (હસ્તરેખા અને સામુદ્રિક શાસ્ત્ર)',
      type: QuestionType.imageUpload,
      required: false,
      localizedText: {
        AppLanguage.guIN:
            'જો તમે ઈચ્છો તો તમારા આખા કુટુંબનો એક સાથેનો ફોટો પણ અપલોડ કરી શકો છો (આ મરજિયાત છે).',
        AppLanguage.hiIN:
            'यदि आप चाहें तो अपने पूरे परिवार का एक साथ फोटो अपलोड कर सकते हैं (यह वैकल्पिक है)।',
        AppLanguage.enIN: 'Optionally upload a Family group photo.',
      },
    ),

    // Category 7: Extra Information (1) -> Total = 35 questions!
    const InterviewQuestion(
      id: 'q29_extra_info',
      categoryKey: 'અંતિમ માહિતી',
      type: QuestionType.textOrVoice,
      required: false,
      localizedText: {
        AppLanguage.guIN:
            'જો તમે કોઈ વધારાની માહિતી કે તમારી કોઈ ખાસ સમસ્યા વિશે મને જણાવવા માંગતા હોય તો આપી શકો છો, નહીં તો હું તમારી સંપૂર્ણ કુંડળી અને રિપોર્ટ બનાવવા આગળ વધું.',
        AppLanguage.hiIN:
            'यदि आप कोई अतिरिक्त जानकारी या अपनी कोई विशेष समस्या बताना चाहते हैं तो दे सकते हैं, अन्यथा मैं आपकी संपूर्ण कुंडली और रिपोर्ट बनाने आगे बढ़ूँ।',
        AppLanguage.enIN:
            'Share any extra information or specific life questions, or proceed to generate your complete Kundali & AI Agent report.',
      },
    ),
  ];

  static List<InterviewQuestion> activeQuestionsFor(
      Map<String, String> answers) {
    return allQuestions
        .where((q) => q.condition == null || q.condition!(answers))
        .toList();
  }
}
