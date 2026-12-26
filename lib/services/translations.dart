/// Bản dịch bổ sung, tra theo chuỗi tiếng Anh.
///
/// Thứ tự trong mỗi danh sách: [Trung, Nhật, Hàn].
const Map<String, List<String>> kTranslations = {
  // --- Tên ngôn ngữ ---
  'Vietnamese': ['越南语', 'ベトナム語', '베트남어'],
  'English': ['英语', '英語', '영어'],
  'Chinese': ['中文', '中国語', '중국어'],
  'Japanese': ['日语', '日本語', '일본어'],
  'Korean': ['韩语', '韓国語', '한국어'],

  // --- Cài đặt ---
  'Settings': ['设置', '設定', '설정'],
  'Small': ['小', '小', '작게'],
  'Default': ['默认', '標準', '기본'],
  'Large': ['大', '大', '크게'],
  'Choose language': ['选择语言', '言語を選択', '언어 선택'],
  'Close': ['关闭', '閉じる', '닫기'],
  'Log out': ['退出登录', 'ログアウト', '로그아웃'],
  'Cancel': ['取消', 'キャンセル', '취소'],
  'Are you sure you want to log out of this account?': [
    '确定要退出此账户吗？',
    'このアカウントからログアウトしますか？',
    '이 계정에서 로그아웃하시겠습니까?',
  ],
  'User': ['用户', 'ユーザー', '사용자'],
  'Joined': ['加入日期', '登録日', '가입일'],
  'Account & Security': ['账户与安全', 'アカウントとセキュリティ', '계정 및 보안'],
  'Remember login': ['记住登录', 'ログイン状態を保持', '로그인 유지'],
  'Automatically log in next time you open the app': [
    '下次打开应用时自动登录',
    '次回起動時に自動でログインします',
    '다음에 앱을 열 때 자동 로그인',
  ],
  'Require login again when reopening the app': [
    '重新打开应用时需要登录',
    'アプリを開き直すと再ログインが必要です',
    '앱을 다시 열면 로그인이 필요합니다',
  ],
  'Appearance & Display': ['外观与显示', '外観と表示', '화면 및 표시'],
  'Dark Mode': ['深色模式', 'ダークモード', '다크 모드'],
  'On': ['已开启', 'オン', '켜짐'],
  'Off': ['已关闭', 'オフ', '꺼짐'],
  'Language': ['语言', '言語', '언어'],
  'Font size': ['字体大小', '文字サイズ', '글자 크기'],
  'About': ['关于', '情報', '정보'],
  'App version': ['应用版本', 'アプリのバージョン', '앱 버전'],
  'Database': ['数据库', 'データベース', '데이터베이스'],
  'Local SQLite (stored on device)': [
    '本地 SQLite（保存在设备上）',
    'ローカル SQLite（端末に保存）',
    '로컬 SQLite(기기에 저장)',
  ],

  // --- Hồ sơ ---
  'Profile': ['个人资料', 'プロフィール', '프로필'],
  'Edit profile': ['编辑资料', 'プロフィールを編集', '프로필 편집'],
  'Edit': ['编辑', '編集', '편집'],
  'Full name': ['姓名', '氏名', '이름'],
  'Date of birth': ['出生日期', '生年月日', '생년월일'],
  'Phone number': ['电话号码', '電話番号', '전화번호'],
  'Occupation': ['职业', '職業', '직업'],
  'User ID': ['用户编号', 'ユーザーID', '사용자 ID'],
  'Email (login)': ['邮箱（用于登录）', 'メール（ログイン用）', '이메일(로그인용)'],
  'Not set': ['未填写', '未設定', '미설정'],
  'Save changes': ['保存更改', '変更を保存', '변경 사항 저장'],
  'Profile updated': ['资料已更新', 'プロフィールを更新しました', '프로필이 업데이트되었습니다'],
  'Update failed': ['更新失败', '更新に失敗しました', '업데이트에 실패했습니다'],
  'Please enter your name': ['请输入姓名', '氏名を入力してください', '이름을 입력하세요'],
  'Invalid phone number': ['电话号码无效', '電話番号が正しくありません', '올바르지 않은 전화번호입니다'],
  'Invalid email': ['邮箱无效', 'メールアドレスが正しくありません', '올바르지 않은 이메일입니다'],

  // --- Màn hình chính ---
  'Personal Expense Tracker': ['个人记账', '家計簿', '개인 가계부'],
  'Home': ['首页', 'ホーム', '홈'],
  'Transactions': ['交易', '取引', '거래'],
  'Statistics': ['统计', '統計', '통계'],
  '{0} Tab': ['{0}页面', '{0}タブ', '{0} 탭'],
  'Owner': ['负责人', '担当', '담당'],
  'Member 2': ['成员 2', 'メンバー2', '팀원 2'],
  'Member 3': ['成员 3', 'メンバー3', '팀원 3'],
  'Shows total balance, monthly income/expense, and recent transactions.': [
    '显示总余额、本月收支和最近的交易。',
    '総残高、今月の収支、最近の取引を表示します。',
    '총잔액, 이번 달 수입/지출, 최근 거래를 표시합니다.',
  ],
  'Manage transactions: add, edit, delete, and filter by category.': [
    '管理交易：添加、编辑、删除并按类别筛选。',
    '取引の追加・編集・削除、カテゴリ別の絞り込みを行います。',
    '거래 추가, 수정, 삭제 및 카테고리별 필터링.',
  ],
  'Pie/bar charts (fl_chart), budget limits, and CSV export.': [
    '饼图/柱状图 (fl_chart)、预算限额和 CSV 导出。',
    '円・棒グラフ (fl_chart)、予算上限、CSV出力。',
    '원형/막대 차트(fl_chart), 예산 한도, CSV 내보내기.',
  ],
};

/// Bản đồ dịch các thông báo lỗi tiếng Việt từ [AuthController] sang tiếng Anh.
const Map<String, String> kErrorMessages = {
  'Email hoặc mật khẩu không chính xác.': 'Incorrect email or password.',
  'Email này đã được đăng ký.': 'This email is already registered.',
  'Mật khẩu hiện tại không đúng.': 'Current password is incorrect.',
  'Mật khẩu mới phải có ít nhất 6 ký tự.':
      'New password must be at least 6 characters.',
  'Mật khẩu mới phải khác mật khẩu hiện tại.':
      'New password must be different from current password.',
  'Không đổi được mật khẩu.': 'Could not change password.',
  'Không tìm thấy tài khoản nào với email này.':
      'No account found with this email.',
  'Không thể đặt lại mật khẩu. Vui lòng thử lại.':
      'Could not reset password. Please try again.',
  'Không cập nhật được hồ sơ.': 'Could not update profile.',
  'Email chưa được xác nhận. Vui lòng kiểm tra hòm thư để xác nhận tài khoản.':
      'Email is not verified yet. Please check your inbox to verify your account.',
  'Mã xác nhận không đúng hoặc đã hết hạn.':
      'Verification code is invalid or has expired.',
  'Mã khôi phục không đúng hoặc đã hết hạn.':
      'Recovery code is invalid or has expired.',
  'Không thể gửi email xác nhận.': 'Could not send verification email.',
  'Không thể gửi email khôi phục mật khẩu.':
      'Could not send password recovery email.',
  'Đã gửi lại liên kết và mã xác nhận đến hòm thư.':
      'Verification link and code resent to your inbox.',
  'Đã gửi lại liên kết và mã khôi phục đến hòm thư.':
      'Recovery link and code resent to your inbox.',
};

