import mongoose from "mongoose";

const calculateCardGradeSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "User",
      required: true,
    },
    input: {
      lr: { type: String, required: true },
      tb: { type: String, required: true },
      aiGrade: { type: Number, default: null },
    },
    output: {
      PSA: { type: String, required: true },
      TAG: { type: String, required: true },
      CGC: { type: String, required: true },
      SGC: { type: String, required: true },       
      Beckett: { type: String, required: true },   
      aiGrade: { type: Number, default: null },
      isAiGradeValidate: { type: Boolean, default: null },
    },
  },
  { timestamps: true }
);

const CalculateCardGrade = mongoose.model(
  "CalculateCardGrade",
  calculateCardGradeSchema
);

export default CalculateCardGrade;
