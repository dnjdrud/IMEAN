package com.imean.userservice.couple.model.dto;

public class CoupleRequestDTO {
    private String targetMemberCode;

    public CoupleRequestDTO() {
    }

    public CoupleRequestDTO(String targetMemberCode) {
        this.targetMemberCode = targetMemberCode;
    }

    public String getTargetMemberCode() {
        return targetMemberCode;
    }

    public void setTargetMemberCode(String targetMemberCode) {
        this.targetMemberCode = targetMemberCode;
    }
}