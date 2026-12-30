import React, { useState } from 'react';
import { StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { Ionicons } from '@expo/vector-icons';

interface MenuItem {
  id: string;
  title: string;
  subtitle: string;
  iconName: keyof typeof Ionicons.glyphMap;
  iconColor: string;
  iconBg: string;
}

const MENU_ITEMS: MenuItem[] = [
  {
    id: 'family',
    title: '가족 관리',
    subtitle: '연결된 가족을 관리해요',
    iconName: 'people',
    iconColor: '#E56B4E',
    iconBg: '#FCEAE4',
  },
  {
    id: 'alarm',
    title: '알림 설정',
    subtitle: '복약, 안부, 미응답 알림',
    iconName: 'settings-outline',
    iconColor: '#4B4540',
    iconBg: '#F1F1F0',
  },
  {
    id: 'appSetting',
    title: '앱 설정',
    subtitle: '글자 크기, 화면 밝기 등',
    iconName: 'grid-outline',
    iconColor: '#4B4540',
    iconBg: '#F1F1F0',
  },
  {
    id: 'guide',
    title: '이용 안내',
    subtitle: '주요 기능과 사용법',
    iconName: 'information-circle-outline',
    iconColor: '#4B4540',
    iconBg: '#F1F1F0',
  },
];

export default function MoreScreen() {
  // 눌린 메뉴 ID를 기억하는 상태 변수 (값이 바뀌면 화면이 자동으로 다시 그려짐)
  const [selectedId, setSelectedId] = useState<string | null>(null);

  const selectedItem = MENU_ITEMS.find((item) => item.id === selectedId);

  return (
    <View style={styles.container}>
      <Text style={styles.headerTitle}>더보기</Text>

      {MENU_ITEMS.map((item) => {
        const isSelected = item.id === selectedId;
        return (
          <TouchableOpacity
            key={item.id}
            style={[styles.card, isSelected && styles.cardSelected]}
            activeOpacity={0.75}
            onPress={() => setSelectedId(item.id)}
          >
            <View style={[styles.iconCircle, { backgroundColor: item.iconBg }]}>
              <Ionicons name={item.iconName} size={22} color={item.iconColor} />
            </View>

            <View style={styles.textBox}>
              <Text style={styles.cardTitle}>{item.title}</Text>
              <Text style={styles.cardSub}>{item.subtitle}</Text>
            </View>

            <Ionicons name="chevron-forward" size={18} color="#9C918A" />
          </TouchableOpacity>
        );
      })}

      {/* 메뉴를 눌렀을 때만 하단에 안내 카드 표시 (조건부 렌더링) */}
      {selectedItem && (
        <View style={styles.noticeBox}>
          <Text style={styles.noticeText}>
            선택한 메뉴: {selectedItem.title}
          </Text>
        </View>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#FBF7F4',
    paddingHorizontal: 20,
    paddingTop: 28,
  },
  headerTitle: {
    fontSize: 24,
    fontWeight: '700',
    color: '#1F1B18',
    marginBottom: 20,
  },
  card: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: '#FFFFFF',
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#F0E7E1',
    padding: 16,
    marginBottom: 12,
    gap: 14,
  },
  cardSelected: {
    borderColor: '#E56B4E',
    backgroundColor: '#FFFDFC',
  },
  iconCircle: {
    width: 44,
    height: 44,
    borderRadius: 22,
    alignItems: 'center',
    justifyContent: 'center',
  },
  textBox: {
    flex: 1,
  },
  cardTitle: {
    fontSize: 16,
    fontWeight: '700',
    color: '#1F1B18',
  },
  cardSub: {
    fontSize: 13,
    color: '#6F655E',
    marginTop: 3,
  },
  noticeBox: {
    marginTop: 12,
    backgroundColor: '#FCEAE4',
    borderRadius: 14,
    padding: 14,
  },
  noticeText: {
    fontSize: 14,
    fontWeight: '600',
    color: '#C84B2E',
    textAlign: 'center',
  },
});