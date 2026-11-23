import 'dotenv/config';
import { MatchFormat, MatchStatus, Position, PrismaClient, SurfaceType, TeamRole } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  console.log('Seeding HoopZone database...');

  const passwordHash = await bcrypt.hash('HoopZone123!', 10);

  const captainOne = await prisma.user.upsert({
    where: { email: 'marcus@hoopzone.app' },
    update: {},
    create: {
      email: 'marcus@hoopzone.app',
      username: 'marcus_buckets',
      passwordHash,
      position: Position.PG,
      heightCm: 185,
      avatarConfig: {
        skinColor: '#8D5524',
        hairStyle: 'fade',
        hairColor: '#141414',
        facialHair: 'goatee',
      },
    },
  });

  const captainTwo = await prisma.user.upsert({
    where: { email: 'elena@hoopzone.app' },
    update: {},
    create: {
      email: 'elena@hoopzone.app',
      username: 'elena_swish',
      passwordHash,
      position: Position.SF,
      heightCm: 178,
      avatarConfig: {
        skinColor: '#F1C27D',
        hairStyle: 'afro',
        hairColor: '#3B2818',
        facialHair: 'none',
      },
    },
  });

  const teamAlpha = await prisma.team.upsert({
    where: { name: 'Harlem Flyers' },
    update: { eloRating: 1140, wins: 6, losses: 2 },
    create: {
      name: 'Harlem Flyers',
      tag: 'HRLM',
      inviteCode: 'HRLM01',
      captainId: captainOne.id,
      eloRating: 1140,
      wins: 6,
      losses: 2,
      logoConfig: {
        iconName: 'flame',
        primaryColor: '#FF5E1A',
        secondaryColor: '#161A23',
      },
      jerseyConfig: {
        pattern: 'striped',
        primaryColor: '#FF5E1A',
        secondaryColor: '#161A23',
        accentColor: '#00E5FF',
      },
      members: {
        create: {
          userId: captainOne.id,
          jerseyNumber: 3,
          role: TeamRole.CAPTAIN,
        },
      },
    },
  });

  const teamBeta = await prisma.team.upsert({
    where: { name: 'Bosphorus Ballers' },
    update: { eloRating: 1225, wins: 9, losses: 1 },
    create: {
      name: 'Bosphorus Ballers',
      tag: 'BSPH',
      inviteCode: 'BSPH02',
      captainId: captainTwo.id,
      eloRating: 1225,
      wins: 9,
      losses: 1,
      logoConfig: {
        iconName: 'crown',
        primaryColor: '#00E5FF',
        secondaryColor: '#161A23',
      },
      jerseyConfig: {
        pattern: 'gradient',
        primaryColor: '#00E5FF',
        secondaryColor: '#3B82F6',
        accentColor: '#FACC15',
      },
      members: {
        create: {
          userId: captainTwo.id,
          jerseyNumber: 23,
          role: TeamRole.CAPTAIN,
        },
      },
    },
  });

  const courtsData = [
    // --- ISTANBUL (Anadolu Yakası) ---
    {
      name: 'Yoğurtçu Parkı Sahaları',
      description: 'Kadıköy Yoğurtçu Parkı içi ikonik sokak basketbolu sahaları, akşam ışıklandırmalı.',
      latitude: 40.9852,
      longitude: 29.0332,
      hoopCount: 4,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Moda Sahil Basketbol Sahası',
      description: 'Deniz kenarında 3v3 ve 5v5 akşam maçlarının vazgeçilmezi.',
      latitude: 40.9806,
      longitude: 29.0268,
      hoopCount: 2,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Kalamış Atatürk Parkı',
      description: 'Geniş tartan zeminli, çoklu potalı popüler Kadıköy kompleksi.',
      latitude: 40.9776,
      longitude: 29.0405,
      hoopCount: 6,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainTwo.id,
    },
    {
      name: 'Caddebostan Sahil Sahaları',
      description: 'Bağdat Caddesi sahil şeridinde yüksek tempolu akşam maçları.',
      latitude: 40.9658,
      longitude: 29.0645,
      hoopCount: 4,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Suadiye Sahil Parkı',
      description: 'Suadiye sahil yürüyüş yolu kenarında sürekli aktif 3v3 sahası.',
      latitude: 40.9584,
      longitude: 29.0802,
      hoopCount: 2,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Bostancı Sahil Parkı',
      description: 'Bostancı iskelesi yakınında tam saha ve 3v3 potalar.',
      latitude: 40.9542,
      longitude: 29.0955,
      hoopCount: 4,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainTwo.id,
    },
    {
      name: 'Maltepe Orhangazi Şehir Parkı',
      description: 'Sahil dolgu alanında çoklu potalı dev basketbol kompleksi.',
      latitude: 40.9248,
      longitude: 29.1255,
      hoopCount: 8,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Göztepe Özgürlük Parkı',
      description: 'Park içinde gölgelikli ve temiz zeminli sokak basketbolu alanı.',
      latitude: 40.9773,
      longitude: 29.0658,
      hoopCount: 4,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Ataşehir Atatürk Parkı',
      description: 'Işıklandırmalı, akşam saatlerinde aktif 5v5 sahası.',
      latitude: 40.9922,
      longitude: 29.1155,
      hoopCount: 4,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainTwo.id,
    },
    {
      name: 'Üsküdar Harem Sahil Sahası',
      description: 'Tarihi yarımada manzarasına karşı akşam 3v3 maçları.',
      latitude: 41.0118,
      longitude: 29.0125,
      hoopCount: 2,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: false,
      createdById: captainOne.id,
    },
    // --- ISTANBUL (Avrupa Yakası) ---
    {
      name: 'Abbasağa Parkı Sahası',
      description: 'Beşiktaş merkezde üniversite öğrencilerinin buluşma noktası.',
      latitude: 41.0459,
      longitude: 29.0072,
      hoopCount: 2,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Maçka Demokrasi Parkı',
      description: 'Nişantaşı-Beşiktaş hattında ağaçlar içinde popüler saha.',
      latitude: 41.0442,
      longitude: 28.9935,
      hoopCount: 2,
      surfaceType: SurfaceType.CONCRETE,
      isVerified: true,
      createdById: captainTwo.id,
    },
    {
      name: 'Bebek Parkı Basketbol',
      description: 'Boğaz manzaralı efsanevi Bebek sahası.',
      latitude: 41.0768,
      longitude: 29.0430,
      hoopCount: 2,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Etiler Sanatçılar Parkı',
      description: 'Etiler merkezde akşamları rekabetçi 3v3 ve 5v5 maçlar.',
      latitude: 41.0815,
      longitude: 29.0312,
      hoopCount: 4,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainTwo.id,
    },
    {
      name: 'Ortaköy Dereboyu Sahası',
      description: 'Ortaköy vadisinde hızlı 3v3 maçlar.',
      latitude: 41.0528,
      longitude: 29.0252,
      hoopCount: 2,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: false,
      createdById: captainTwo.id,
    },
    {
      name: 'Bakırköy Sahil Parkı',
      description: 'Avrupa yakası sahil şeridinde geniş kapasiteli sahalar.',
      latitude: 40.9735,
      longitude: 28.8765,
      hoopCount: 4,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Florya Sosyal Tesisler Sahası',
      description: 'Deniz kenarında temiz zeminli hafta sonu basketbol noktası.',
      latitude: 40.9705,
      longitude: 28.7975,
      hoopCount: 4,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainOne.id,
    },
    // --- IZMIR (Karşıyaka, Bornova, Konak, Göztepe, Buca) ---
    {
      name: 'Bostanlı Sahil Basketbol',
      description: 'Karşıyaka Bostanlı sahilinde İzmir sokak basketbolunun kalbi.',
      latitude: 38.4552,
      longitude: 27.0955,
      hoopCount: 6,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Mavişehir Sahil Parkı',
      description: 'Mavişehir yürüyüş bandı üzerinde rüzgara karşı keyifli potalar.',
      latitude: 38.4748,
      longitude: 27.0752,
      hoopCount: 4,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainTwo.id,
    },
    {
      name: 'Karşıyaka Alaybey Sahil',
      description: 'Karşıyaka iskele hattında akşamları yoğun 3v3 maçlar.',
      latitude: 38.4568,
      longitude: 27.1235,
      hoopCount: 2,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Bayraklı Sahil Rekreasyon',
      description: 'Körfez manzaralı, yeni nesil tartan zeminli basketbol sahaları.',
      latitude: 38.4622,
      longitude: 27.1605,
      hoopCount: 4,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainTwo.id,
    },
    {
      name: 'Alsancak Kültürpark',
      description: 'İzmir merkezde ağaçlar altında gölgelikli tam saha basketbol alanı.',
      latitude: 38.4278,
      longitude: 27.1436,
      hoopCount: 4,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainTwo.id,
    },
    {
      name: 'Güzelyalı / Göztepe Sahil',
      description: 'Göztepe sahil şeridinde gün batımında yüksek tempolu maçlar.',
      latitude: 38.3998,
      longitude: 27.0828,
      hoopCount: 4,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'İnciraltı Kent Ormanı Sahaları',
      description: 'Hafta sonu turnuvalarının ve kalabalık 5v5 runs maçlarının adresi.',
      latitude: 38.4048,
      longitude: 27.0365,
      hoopCount: 6,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainTwo.id,
    },
    {
      name: 'Bornova Aşık Veysel Rekreasyon',
      description: 'Bornova gençliğinin akşam ışıklandırmalı ana basketbol merkezi.',
      latitude: 38.4595,
      longitude: 27.2068,
      hoopCount: 6,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Bornova Büyükpark Sahası',
      description: 'Bornova merkezde hızlı 3v3 streetball karşılaşmaları.',
      latitude: 38.4652,
      longitude: 27.2165,
      hoopCount: 2,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainTwo.id,
    },
    {
      name: 'Buca Hasanağa Bahçesi',
      description: 'Üniversite çevresinde her akşam dolu olan popüler park sahaları.',
      latitude: 38.3872,
      longitude: 27.1758,
      hoopCount: 4,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainOne.id,
    },
    // --- ANKARA ---
    {
      name: 'Anıtpark Basketbol Sahaları',
      description: 'Bahçelievler/Tandoğan merkezde yoğun rekabetli 3v3 & 5v5 sahalar.',
      latitude: 39.9278,
      longitude: 32.8369,
      hoopCount: 4,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Dikmen Vadisi Sahası',
      description: 'Vadi içinde temiz zeminli basketbol sahaları.',
      latitude: 39.8926,
      longitude: 32.8519,
      hoopCount: 2,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainTwo.id,
    },
    // --- IZMIR ---
    {
      name: 'Bostanlı Sahil Basketbol',
      description: 'Karşıyaka Bostanlı sahilinde deniz esintili ikonik sahalar.',
      latitude: 38.4529,
      longitude: 27.0942,
      hoopCount: 6,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Alsancak Kültürpark',
      description: 'İzmir merkezde gölgelikli tam saha basketbol alanı.',
      latitude: 38.4278,
      longitude: 27.1436,
      hoopCount: 4,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainTwo.id,
    },
    // --- SAN FRANCISCO (iOS Simulator Default Location) ---
    {
      name: 'Alice Marble Courts',
      description: 'Iconic Russian Hill rooftop courts with Golden Gate views.',
      latitude: 37.8017,
      longitude: -122.4197,
      hoopCount: 4,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Mission Playground Courts',
      description: 'High-energy Mission District outdoor courts.',
      latitude: 37.7596,
      longitude: -122.4214,
      hoopCount: 2,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainTwo.id,
    },
    {
      name: 'Panhandle Park Courts',
      description: 'Shaded full-court runs near Golden Gate Park.',
      latitude: 37.7726,
      longitude: -122.4445,
      hoopCount: 2,
      surfaceType: SurfaceType.CONCRETE,
      isVerified: true,
      createdById: captainOne.id,
    },
    // --- NEW YORK ---
    {
      name: 'Rucker Park',
      description: 'Iconic Harlem streetball court at 155th St and Frederick Douglass Blvd.',
      latitude: 40.8294,
      longitude: -73.9363,
      hoopCount: 2,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'West 4th Street Courts (The Cage)',
      description: 'Famous fenced-in Greenwich Village streetball court.',
      latitude: 40.7316,
      longitude: -74.0005,
      hoopCount: 2,
      surfaceType: SurfaceType.ASPHALT,
      isVerified: true,
      createdById: captainOne.id,
    },
    {
      name: 'Brooklyn Bridge Park Pier 2',
      description: 'Waterfront covered courts with stunning Manhattan skyline views.',
      latitude: 40.6996,
      longitude: -73.9985,
      hoopCount: 6,
      surfaceType: SurfaceType.TARTAN,
      isVerified: true,
      createdById: captainTwo.id,
    },
  ];

  const createdCourts = [];
  for (const courtData of courtsData) {
    const existing = await prisma.court.findFirst({
      where: { name: courtData.name },
    });

    const court = existing
      ? await prisma.court.update({
          where: { id: existing.id },
          data: {
            latitude: courtData.latitude,
            longitude: courtData.longitude,
            description: courtData.description,
          },
        })
      : await prisma.court.create({
          data: courtData,
        });

    await prisma.$executeRaw`
      UPDATE "Court"
      SET location = ST_SetSRID(ST_MakePoint(${courtData.longitude}, ${courtData.latitude}), 4326)
      WHERE id = ${court.id}::uuid
    `;

    createdCourts.push(court);
  }

  const existingMatchCount = await prisma.match.count();
  if (existingMatchCount <= 2 && createdCourts.length >= 6) {
    const inThreeHours = new Date(Date.now() + 3 * 60 * 60 * 1000);
    const tomorrow = new Date(Date.now() + 24 * 60 * 60 * 1000);
    const twoDays = new Date(Date.now() + 48 * 60 * 60 * 1000);

    await prisma.match.createMany({
      data: [
        {
          courtId: createdCourts[0].id, // Yoğurtçu Parkı
          hostTeamId: teamBeta.id,
          format: MatchFormat.THREE_V_THREE,
          scheduledAt: inThreeHours,
          status: MatchStatus.OPEN,
        },
        {
          courtId: createdCourts[1].id, // Moda Sahil
          hostTeamId: teamAlpha.id,
          format: MatchFormat.FIVE_V_FIVE,
          scheduledAt: tomorrow,
          status: MatchStatus.OPEN,
        },
        {
          courtId: createdCourts[2].id, // Kalamış
          hostTeamId: teamBeta.id,
          format: MatchFormat.THREE_V_THREE,
          scheduledAt: twoDays,
          status: MatchStatus.OPEN,
        },
        {
          courtId: createdCourts[6].id, // Abbasağa
          hostTeamId: teamAlpha.id,
          format: MatchFormat.ONE_V_ONE,
          scheduledAt: tomorrow,
          status: MatchStatus.OPEN,
        },
        {
          courtId: createdCourts[16].id, // Alice Marble SF
          hostTeamId: teamAlpha.id,
          format: MatchFormat.THREE_V_THREE,
          scheduledAt: tomorrow,
          status: MatchStatus.OPEN,
        },
      ],
    });
  }

  if (createdCourts.length >= 2) {
    const expiresInTwoHours = new Date(Date.now() + 2 * 60 * 60 * 1000);
    await prisma.courtCheckIn.upsert({
      where: {
        courtId_userId: {
          courtId: createdCourts[0].id,
          userId: captainOne.id,
        },
      },
      update: { expiresAt: expiresInTwoHours },
      create: {
        courtId: createdCourts[0].id,
        userId: captainOne.id,
        expiresAt: expiresInTwoHours,
      },
    });
    await prisma.courtCheckIn.upsert({
      where: {
        courtId_userId: {
          courtId: createdCourts[0].id,
          userId: captainTwo.id,
        },
      },
      update: { expiresAt: expiresInTwoHours },
      create: {
        courtId: createdCourts[0].id,
        userId: captainTwo.id,
        expiresAt: expiresInTwoHours,
      },
    });
  }

  console.log(`Seed completed: 2 users, 2 teams, ${createdCourts.length} courts, and sample matches.`);
}

main()
  .catch((error) => {
    console.error('Seed failed:', error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
