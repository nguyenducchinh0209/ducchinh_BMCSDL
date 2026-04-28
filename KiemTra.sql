SET serveroutput on
SET define on
SET echo on
SET linesize 2048
SET escape off
SET timing on
SET trimspool on
SET serveroutput on

--MaHoaCong
CREATE OR REPLACE FUNCTION encode_add(input_str VARCHAR2, key NUMBER) RETURN VARCHAR2 IS
    result VARCHAR2(32767) := '';
    i NUMBER;
    ch CHAR(1);
    code NUMBER;
BEGIN
    FOR i IN 1..LENGTH(input_str) LOOP
        ch := SUBSTR(input_str, i, 1);
        code := ASCII(ch);
        -- Ch? mã hóa ký t? bàn phím, gi? nguyên ngoài ph?m vi
        IF code BETWEEN 32 AND 126 THEN
            code := MOD(code - 32 + key, 95) + 32;
        END IF;
        result := result || CHR(code);
    END LOOP;
    RETURN result;
END;
/
--GiaiMaCong
CREATE OR REPLACE FUNCTION decode_add(input_str VARCHAR2, key NUMBER) RETURN VARCHAR2 IS
    result VARCHAR2(32767) := '';
    i NUMBER;
    ch CHAR(1);
    code NUMBER;
BEGIN
    FOR i IN 1..LENGTH(input_str) LOOP
        ch := SUBSTR(input_str, i, 1);
        code := ASCII(ch);
        IF code BETWEEN 32 AND 126 THEN
            code := MOD(code - 32 - key + 95, 95) + 32;
        END IF;
        result := result || CHR(code);
    END LOOP;
    RETURN result;
END;
/
--MaHoaNhan
CREATE OR REPLACE FUNCTION encode_mul(input_str VARCHAR2, key NUMBER) RETURN VARCHAR2 IS
    result VARCHAR2(32767) := '';
    i NUMBER;
    ch CHAR(1);
    code NUMBER;
BEGIN
    FOR i IN 1..LENGTH(input_str) LOOP
        ch := SUBSTR(input_str, i, 1);
        code := ASCII(ch);
        IF code BETWEEN 32 AND 126 THEN
            code := MOD((code - 32) * key, 95) + 32;
        END IF;
        result := result || CHR(code);
    END LOOP;
    RETURN result;
END;
/

--GiaiMaNhan
CREATE OR REPLACE FUNCTION decode_mul(input_str VARCHAR2, key NUMBER) RETURN VARCHAR2 IS
    result VARCHAR2(32767) := '';
    i NUMBER;
    ch CHAR(1);
    code NUMBER;
    inv_key NUMBER;
    function modinv(a IN NUMBER, m IN NUMBER) RETURN NUMBER IS
        t NUMBER := 0;
        newt NUMBER := 1;
        r NUMBER := m;
        newr NUMBER := a;
        quotient NUMBER;
        temp NUMBER;
    BEGIN
        WHILE newr <> 0 LOOP
            quotient := FLOOR(r / newr);
            temp := t - quotient * newt;
            t := newt;
            newt := temp;
            temp := r - quotient * newr;
            r := newr;
            newr := temp;
        END LOOP;
        IF r > 1 THEN
            RETURN NULL;
        END IF;
        IF t < 0 THEN
            t := t + m;
        END IF;
        RETURN t;
    END;
BEGIN
    inv_key := modinv(key, 95);
    IF inv_key IS NULL THEN
        RAISE_APPLICATION_ERROR(-20001, 'Key không có ngh?ch ??o modulo 95');
    END IF;

    FOR i IN 1..LENGTH(input_str) LOOP
        ch := SUBSTR(input_str, i, 1);
        code := ASCII(ch);
        IF code BETWEEN 32 AND 126 THEN
            code := MOD((code - 32) * inv_key, 95) + 32;
        END IF;
        result := result || CHR(code);
    END LOOP;
    RETURN result;
END;
/
--Ma hoa cong cot nao do khi them du lieu vao
CREATE OR REPLACE TRIGGER trg_Mahoa_Insert_Cong
BEFORE INSERT ON SINHVIEN
FOR EACH ROW
BEGIN
    -- Chon bang nao cung dc
    IF :NEW.MATKHAU IS NOT NULL THEN
        :NEW.MATKHAU := encode_add(:NEW.MATKHAU, 5);
    END IF;
END;
/
--Giai ma cong
SELECT MASV, decode_add(MATKHAU, 5) as MATKHAU_GIAIMA FROM SINHVIEN;
/
--RSA
CREATE OR REPLACE PACKAGE CRYPTO AS 
FUNCTION RSA_ENCRYPT(PLAIN_TEXT VARCHAR2,PRIVATE_KEY VARCHAR2) RETURN VARCHAR2
AS
LANGUAGE JAVA NAME 'com/dishtavar/crypto4ora/RSAUtil.encrypt (java.lang.String,java.lang.String) return java.lang.String';


FUNCTION RSA_DECRYPT(ENCRYPTED_TEXT VARCHAR2,PUBLIC_KEY VARCHAR2) RETURN VARCHAR2
AS
LANGUAGE JAVA NAME 'com/dishtavar/crypto4ora/RSAUtil.decrypt (java.lang.String,java.lang.String) return java.lang.String';


FUNCTION RSA_SIGN(HASH_MESSAGE VARCHAR2,PUBLIC_KEY VARCHAR2) RETURN VARCHAR2
AS
LANGUAGE JAVA NAME 'com/dishtavar/crypto4ora/RSAUtil.sign (java.lang.String,java.lang.String) return java.lang.String';


FUNCTION RSA_VERIFY(PLAIN_HASH VARCHAR2,SIGNNED_HASH VARCHAR2,PRIVATE_KEY VARCHAR2) RETURN BOOLEAN
AS
LANGUAGE JAVA NAME 'com/dishtavar/crypto4ora/RSAUtil.verify (java.lang.String,java.lang.String,java.lang.String) return java.lang.Boolean';

FUNCTION RSA_GENERATE_KEYS(KEY_SIZE NUMBER) RETURN VARCHAR2
AS
LANGUAGE JAVA NAME 'com/dishtavar/crypto4ora/GenerateKey.generateRSAKeys (java.lang.Integer) return java.lang.String';

END CRYPTO;

--Tao table chua key
CREATE TABLE SYSTEM_KEYS (
    KEY_ID NUMBER PRIMARY KEY,
    KEY_TYPE VARCHAR2(20), -- 'RSA'
    PUBLIC_VAL CLOB,       -- L?u Public Key
    PRIVATE_VAL CLOB       -- L?u Private Key (C?n b?o m?t tuy?t ??i)
);

--Ma hoa RSA cot khi them du lieu
CREATE OR REPLACE TRIGGER TRG_RSA_ENCRYPT_LUONG
BEFORE INSERT ON NHANVIEN
FOR EACH ROW
DECLARE
    v_pub_key VARCHAR2(4000);
BEGIN
    -- 1. L?y Public Key t? b?ng qu?n lý Key (Gi? s? ID = 1)
    SELECT PUBLIC_VAL INTO v_pub_key
    FROM SYSTEM_KEYS 
    WHERE KEY_ID = 1;

    -- 2. Th?c hi?n mã hóa c?t LUONG (gi? s? d? li?u vào là chu?i)
    -- S? d?ng hàm RSA_ENCRYPT t? Package CRYPTO b?n ?ã t?o
    IF :NEW.LUONG IS NOT NULL THEN
        :NEW.LUONG := CRYPTO.RSA_ENCRYPT(:NEW.LUONG, v_pub_key);
    END IF;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20001, 'Khong tim thay Public Key de ma hoa.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20002, 'Loi ma hoa RSA: ' || SQLERRM);
END;
/