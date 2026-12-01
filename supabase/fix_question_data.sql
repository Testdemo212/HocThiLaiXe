-- =====================================================================
-- HocThiLaiXe.app  -  sua du lieu ngan hang 600 cau (2025_v1)
-- TRANG THAI: CHUA CHAY. Chi chay sau khi chu du an kiem tra va dong y.
--
-- Nguon: bo-600-cau-hoi-danh-cho-s.pdf (dap an = phuong an duoc GACH CHAN trong PDF).
-- Script tach du lieu: tools/extract_questions_from_pdf.py
-- Bao cao doi chieu:   docs/QUESTION_BANK_VALIDATION_REPORT.md
--
-- Quy uoc: correct_option luu CHU CAI 'A'..'D' (cot kieu text), khop voi khoa trong cot options
-- (PDF phuong an 1 = A, 2 = B, 3 = C, 4 = D). Ung dung da doc duoc chu cai nay.
-- Khong sua noi dung cau hoi, khong sua thu tu phuong an.
-- Script chi UPDATE cac dong dang co correct_option IS NULL (an toan khi chay lai).
-- =====================================================================
begin;

-- Cau 301, 302, 352: du lieu da nhap bi vo phuong an (bang 2-3 cot trong PDF bi gop sai).
with ds as (select id from public.dataset_versions where version_code = '2025_v1')
update public.questions set options = jsonb_build_object('A', 'Biển 1.', 'B', 'Biển 2.', 'C', 'Biển 1 và biển 3.', 'D', 'Cả ba biển.')
 where question_number = 301 and dataset_version_id = (select id from ds);
with ds as (select id from public.dataset_versions where version_code = '2025_v1')
update public.questions set options = jsonb_build_object('A', 'Cả ba biển.', 'B', 'Biển 2 và biển 3.', 'C', 'Biển 1 và biển 3.', 'D', 'Biển 1 và biển 2.')
 where question_number = 302 and dataset_version_id = (select id from ds);
with ds as (select id from public.dataset_versions where version_code = '2025_v1')
update public.questions set options = jsonb_build_object('A', 'Biển 1.', 'B', 'Biển 2.', 'C', 'Cả hai biển.', 'D', '')
 where question_number = 352 and dataset_version_id = (select id from ds);

-- Tieu de chuong bi dinh vao phuong an cuoi cua cau 180, 205, 263, 300, 485.
-- (Ung dung da tu an phan nay khi hien thi; buoc nay don sach trong database.)
update public.questions q
   set options = (
     select jsonb_object_agg(e.key, btrim(regexp_replace(e.value, '\s*CHƯƠNG\s+[IVX]+\..*$', '', 'n')))
       from jsonb_each_text(q.options) e)
 where q.question_number in (180, 205, 263, 300, 485)
   and q.dataset_version_id = (select id from public.dataset_versions where version_code = '2025_v1')
   and exists (select 1 from jsonb_each_text(q.options) e where e.value ~ 'CHƯƠNG\s+[IVX]+\.');

-- Dap an dung (phuong an duoc gach chan trong PDF)
with ds as (select id from public.dataset_versions where version_code = '2025_v1'),
answers(qn, ans) as (values
  (1,'B'), (2,'B'), (3,'A'), (4,'B'), (5,'B'), (6,'A'), (7,'A'), (8,'B'), (9,'A'), (10,'C'),
  (11,'C'), (12,'C'), (13,'B'), (14,'B'), (15,'B'), (16,'A'), (17,'A'), (18,'A'), (19,'B'), (20,'C'),
  (21,'C'), (22,'B'), (23,'C'), (24,'A'), (25,'C'), (26,'A'), (27,'D'), (28,'C'), (29,'B'), (30,'C'),
  (31,'B'), (32,'C'), (33,'C'), (34,'B'), (35,'D'), (36,'D'), (37,'C'), (38,'A'), (39,'B'), (40,'A'),
  (41,'C'), (42,'A'), (43,'B'), (44,'B'), (45,'C'), (46,'A'), (47,'B'), (48,'C'), (49,'B'), (50,'A'),
  (51,'C'), (52,'A'), (53,'A'), (54,'C'), (55,'A'), (56,'D'), (57,'B'), (58,'D'), (59,'C'), (60,'A'),
  (61,'C'), (62,'B'), (63,'D'), (64,'A'), (65,'A'), (66,'D'), (67,'D'), (68,'A'), (69,'A'), (70,'D'),
  (71,'C'), (72,'B'), (73,'C'), (74,'B'), (75,'D'), (76,'A'), (77,'B'), (78,'B'), (79,'B'), (80,'C'),
  (81,'B'), (82,'A'), (83,'A'), (84,'B'), (85,'C'), (86,'C'), (87,'A'), (88,'D'), (89,'B'), (90,'A'),
  (91,'C'), (92,'B'), (93,'A'), (94,'B'), (95,'D'), (96,'A'), (97,'C'), (98,'A'), (99,'A'), (100,'C'),
  (101,'A'), (102,'D'), (103,'A'), (104,'C'), (105,'A'), (106,'B'), (107,'D'), (108,'A'), (109,'A'), (110,'A'),
  (111,'A'), (112,'B'), (113,'C'), (114,'C'), (115,'C'), (116,'B'), (117,'D'), (118,'A'), (119,'C'), (120,'C'),
  (121,'C'), (122,'B'), (123,'B'), (124,'B'), (125,'A'), (126,'C'), (127,'C'), (128,'B'), (129,'C'), (130,'B'),
  (131,'C'), (132,'D'), (133,'B'), (134,'A'), (135,'A'), (136,'A'), (137,'A'), (138,'D'), (139,'D'), (140,'B'),
  (141,'B'), (142,'A'), (143,'C'), (144,'B'), (145,'A'), (146,'B'), (147,'A'), (148,'A'), (149,'A'), (150,'B'),
  (151,'C'), (152,'D'), (153,'A'), (154,'B'), (155,'C'), (156,'D'), (157,'C'), (158,'C'), (159,'C'), (160,'A'),
  (161,'A'), (162,'C'), (163,'A'), (164,'A'), (165,'D'), (166,'C'), (167,'B'), (168,'A'), (169,'D'), (170,'C'),
  (171,'A'), (172,'C'), (173,'D'), (174,'D'), (175,'D'), (176,'A'), (177,'D'), (178,'C'), (179,'A'), (180,'C'),
  (181,'A'), (182,'A'), (183,'C'), (184,'C'), (185,'C'), (186,'B'), (187,'A'), (188,'B'), (189,'A'), (190,'B'),
  (191,'A'), (192,'A'), (193,'A'), (194,'D'), (195,'A'), (196,'A'), (197,'C'), (198,'A'), (199,'B'), (200,'C'),
  (201,'A'), (202,'D'), (203,'C'), (204,'A'), (205,'D'), (206,'A'), (207,'A'), (208,'B'), (209,'B'), (210,'A'),
  (211,'A'), (212,'B'), (213,'B'), (214,'A'), (215,'A'), (216,'B'), (217,'A'), (218,'C'), (219,'C'), (220,'D'),
  (221,'A'), (222,'B'), (223,'B'), (224,'C'), (225,'A'), (226,'B'), (227,'A'), (228,'D'), (229,'A'), (230,'C'),
  (231,'D'), (232,'B'), (233,'C'), (234,'A'), (235,'C'), (236,'B'), (237,'A'), (238,'A'), (239,'A'), (240,'B'),
  (241,'A'), (242,'C'), (243,'A'), (244,'A'), (245,'A'), (246,'A'), (247,'C'), (248,'A'), (249,'A'), (250,'A'),
  (251,'D'), (252,'A'), (253,'A'), (254,'B'), (255,'C'), (256,'A'), (257,'D'), (258,'D'), (259,'C'), (260,'C'),
  (261,'D'), (262,'D'), (263,'D'), (264,'C'), (265,'C'), (266,'B'), (267,'D'), (268,'A'), (269,'C'), (270,'C'),
  (271,'C'), (272,'A'), (273,'C'), (274,'A'), (275,'B'), (276,'A'), (277,'C'), (278,'B'), (279,'A'), (280,'A'),
  (281,'B'), (282,'C'), (283,'C'), (284,'A'), (285,'C'), (286,'A'), (287,'D'), (288,'B'), (289,'A'), (290,'A'),
  (291,'D'), (292,'A'), (293,'B'), (294,'D'), (295,'D'), (296,'A'), (297,'C'), (298,'B'), (299,'C'), (300,'C'),
  (301,'A'), (302,'D'), (303,'B'), (304,'A'), (305,'C'), (306,'A'), (307,'C'), (308,'C'), (309,'B'), (310,'D'),
  (311,'C'), (312,'B'), (313,'B'), (314,'A'), (315,'B'), (316,'C'), (317,'A'), (318,'A'), (319,'A'), (320,'B'),
  (321,'B'), (322,'B'), (323,'C'), (324,'A'), (325,'B'), (326,'C'), (327,'B'), (328,'A'), (329,'B'), (330,'A'),
  (331,'C'), (332,'D'), (333,'C'), (334,'C'), (335,'A'), (336,'B'), (337,'A'), (338,'B'), (339,'A'), (340,'C'),
  (341,'A'), (342,'A'), (343,'C'), (344,'B'), (345,'A'), (346,'B'), (347,'B'), (348,'B'), (349,'B'), (350,'B'),
  (351,'A'), (352,'A'), (353,'B'), (354,'B'), (355,'A'), (356,'A'), (357,'A'), (358,'B'), (359,'B'), (360,'A'),
  (361,'A'), (362,'B'), (363,'B'), (364,'A'), (365,'B'), (366,'B'), (367,'A'), (368,'C'), (369,'A'), (370,'D'),
  (371,'A'), (372,'C'), (373,'B'), (374,'C'), (375,'A'), (376,'B'), (377,'A'), (378,'D'), (379,'C'), (380,'C'),
  (381,'B'), (382,'A'), (383,'B'), (384,'A'), (385,'C'), (386,'C'), (387,'A'), (388,'B'), (389,'A'), (390,'B'),
  (391,'C'), (392,'B'), (393,'C'), (394,'C'), (395,'A'), (396,'B'), (397,'B'), (398,'B'), (399,'B'), (400,'B'),
  (401,'B'), (402,'C'), (403,'A'), (404,'C'), (405,'B'), (406,'B'), (407,'B'), (408,'A'), (409,'B'), (410,'B'),
  (411,'B'), (412,'B'), (413,'B'), (414,'A'), (415,'A'), (416,'B'), (417,'A'), (418,'C'), (419,'A'), (420,'B'),
  (421,'C'), (422,'A'), (423,'B'), (424,'A'), (425,'B'), (426,'B'), (427,'C'), (428,'A'), (429,'B'), (430,'A'),
  (431,'B'), (432,'C'), (433,'A'), (434,'B'), (435,'A'), (436,'D'), (437,'C'), (438,'D'), (439,'B'), (440,'C'),
  (441,'A'), (442,'A'), (443,'C'), (444,'C'), (445,'A'), (446,'C'), (447,'B'), (448,'C'), (449,'A'), (450,'A'),
  (451,'B'), (452,'B'), (453,'C'), (454,'C'), (455,'A'), (456,'B'), (457,'C'), (458,'C'), (459,'A'), (460,'A'),
  (461,'A'), (462,'A'), (463,'B'), (464,'B'), (465,'B'), (466,'C'), (467,'D'), (468,'A'), (469,'C'), (470,'A'),
  (471,'C'), (472,'B'), (473,'B'), (474,'B'), (475,'B'), (476,'C'), (477,'D'), (478,'B'), (479,'D'), (480,'A'),
  (481,'B'), (482,'D'), (483,'C'), (484,'B'), (485,'A'), (486,'C'), (487,'B'), (488,'A'), (489,'D'), (490,'C'),
  (491,'A'), (492,'B'), (493,'A'), (494,'B'), (495,'B'), (496,'A'), (497,'A'), (498,'B'), (499,'A'), (500,'B'),
  (501,'B'), (502,'B'), (503,'A'), (504,'C'), (505,'A'), (506,'B'), (507,'A'), (508,'A'), (509,'C'), (510,'B'),
  (511,'B'), (512,'B'), (513,'A'), (514,'A'), (515,'B'), (516,'A'), (517,'B'), (518,'A'), (519,'B'), (520,'D'),
  (521,'A'), (522,'B'), (523,'C'), (524,'B'), (525,'A'), (526,'B'), (527,'C'), (528,'C'), (529,'C'), (530,'A'),
  (531,'C'), (532,'B'), (533,'C'), (534,'A'), (535,'C'), (536,'A'), (537,'D'), (538,'B'), (539,'C'), (540,'B'),
  (541,'A'), (542,'B'), (543,'A'), (544,'A'), (545,'B'), (546,'B'), (547,'C'), (548,'C'), (549,'B'), (550,'A'),
  (551,'C'), (552,'B'), (553,'C'), (554,'B'), (555,'B'), (556,'B'), (557,'C'), (558,'D'), (559,'D'), (560,'B'),
  (561,'C'), (562,'B'), (563,'A'), (564,'B'), (565,'B'), (566,'C'), (567,'C'), (568,'B'), (569,'A'), (570,'A'),
  (571,'C'), (572,'B'), (573,'C'), (574,'C'), (575,'B'), (576,'B'), (577,'B'), (578,'D'), (579,'C'), (580,'A'),
  (581,'B'), (582,'C'), (583,'C'), (584,'D'), (585,'A'), (586,'B'), (587,'C'), (588,'B'), (589,'B'), (590,'C'),
  (591,'A'), (592,'A'), (593,'C'), (594,'A'), (595,'B'), (596,'B'), (597,'B'), (598,'B'), (599,'A'), (600,'B')
)
update public.questions q
   set correct_option = a.ans
  from answers a, ds
 where q.dataset_version_id = ds.id
   and q.question_number = a.qn
   and q.correct_option is null;

-- Kiem tra: phai la 600 (moi cau dung 1 dap an) va khong cau nao thieu
do $$
declare n int; declare bad int;
begin
  select count(*) into n from public.questions where correct_option in ('A','B','C','D');
  select count(*) into bad from public.questions q
   where q.correct_option is null
      or coalesce(q.options ->> q.correct_option, '') = '';
  if n <> 600 or bad <> 0 then
    raise exception 'Kiem tra dap an that bai: co dap an=% , loi=%', n, bad;
  end if;
end $$;

commit;

-- Cau diem liet: 60 cau theo Phu luc III, Cong van 2262/CSGT-P5 (07/05/2025).
-- Chay sau khi da chay phan tren (dataset_version 2025_v1).
begin;
with ds as (select id from public.dataset_versions where version_code = '2025_v1')
update public.questions q
   set is_critical = (q.question_number in (
        19,20,21,22,23,24,25,26,27,28,30,32,34,35,47,48,52,53,55,58,
        63,64,65,66,67,68,70,71,72,73,74,85,86,87,88,89,90,91,92,93,
        97,98,102,117,163,165,167,197,198,206,215,226,234,245,246,252,
        253,254,255,260))
  from ds
 where q.dataset_version_id = ds.id;

do $$
declare n int;
begin
  select count(*) into n from public.questions where is_critical;
  if n <> 60 then
    raise exception 'Kiem tra diem liet that bai: co % cau, can 60', n;
  end if;
end $$;
commit;
