import mongoose from "mongoose";

const collectionSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "User",
    },
    name: { type: String, required: true },
    isDefault: { type: Boolean, default: false },
  },
  { timestamps: true }
);

collectionSchema.index({ userId: 1 });
collectionSchema.index({ name: 1 });

const Collection = mongoose.model("Collection", collectionSchema);
export default Collection;
